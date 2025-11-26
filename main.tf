# Підключаємо модуль для S3 та DynamoDB
module "s3_backend" {
  source      = "./modules/s3-backend"                     # module path
  bucket_name = "terraform-state-bucket-oleksandra-001001" # S3-bucket name
  table_name  = "terraform-locks"                          # DynamoDB table name for state locking in DynamoDB
}

# Підключаємо модуль для VPC
module "vpc" {
  source             = "./modules/vpc"                               # module path for VPC
  vpc_cidr_block     = "10.0.0.0/16"                                 # CIDR block for VPC
  public_subnets     = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"] # Public subnets
  private_subnets    = ["10.0.4.0/24", "10.0.5.0/24", "10.0.6.0/24"] # Private subnets
  availability_zones = ["us-west-2a", "us-west-2b", "us-west-2c"]    # Availability zones
  vpc_name           = "vpc-devops-project"                          # Name for VPC
}

# Підключаємо модуль ECR
module "ecr" {
  source       = "./modules/ecr"
  ecr_name     = "devops-project"
  scan_on_push = true
}

# Підключаємо модуль EKS
module "eks" {
  source        = "./modules/eks"
  cluster_name  = "eks-cluster-devops-project" # Cluster name
  subnet_ids    = module.vpc.public_subnets    # subnets ID 
  instance_type = "t3.medium"                  # instance type
  desired_size  = 4                            # desired number of nodes
  max_size      = 8                            # max number of nodes
  min_size      = 4                            # min number of nodes
}

locals {
  eks_cluster_name = module.eks.eks_cluster_name
}

data "aws_eks_cluster" "eks" {
  name       = local.eks_cluster_name
  depends_on = [module.eks]
}

data "aws_eks_cluster_auth" "eks" {
  name       = local.eks_cluster_name
  depends_on = [module.eks]
}

provider "kubernetes" {
  host = data.aws_eks_cluster.eks.endpoint

  cluster_ca_certificate = base64decode(
    data.aws_eks_cluster.eks.certificate_authority[0].data
  )

  token = data.aws_eks_cluster_auth.eks.token
}

provider "helm" {
  kubernetes = {
    host = data.aws_eks_cluster.eks.endpoint

    cluster_ca_certificate = base64decode(
      data.aws_eks_cluster.eks.certificate_authority[0].data
    )

    token = data.aws_eks_cluster_auth.eks.token
  }
}

module "jenkins" {
  source            = "./modules/jenkins"
  depends_on        = [module.eks]
  cluster_name      = module.eks.eks_cluster_name
  oidc_provider_arn = module.eks.oidc_provider_arn
  oidc_provider_url = module.eks.oidc_provider_url
  github_username   = var.github_username
  github_password   = var.github_password

  providers = {
    helm       = helm
    kubernetes = kubernetes
  }
}

module "argo-cd" {
  source        = "./modules/argo-cd"
  namespace     = "argocd"
  chart_version = "5.51.6"

  github_username = var.github_username
  github_password = var.github_password
}

module "rds" {
  source = "./modules/rds"

  ###############################
  # General Settings
  ###############################

  name       = "myapp-db" # Name prefix for the RDS/Aurora resources
  use_aurora = false       # If true → create Aurora cluster; if false → create a standard RDS instance

  instance_class      = "db.t3.medium"  # Instance type for RDS (ignored for Aurora, which uses instance_class per node)
  allocated_storage   = 20              # Initial storage size in GB (RDS only)
  db_name             = "myapp"         # Initial database name
  username            = "postgres"      # Master username
  password            = "admin123AWS23" # Master password (should be stored in AWS Secrets Manager instead)
  publicly_accessible = true            # Whether the DB instance should have a public endpoint
  multi_az            = true            # Enables Multi-AZ deployment for high availability (RDS only)

  ###############################
  # Networking
  ###############################

  subnet_private_ids = module.vpc.private_subnets # Subnets where DB instances will be placed
  subnet_public_ids  = module.vpc.public_subnets  # Public subnets (only used if publicly_accessible = true)
  vpc_id             = module.vpc.vpc_id          # VPC ID for security group creation

  ###############################
  # Backup & Maintenance
  ###############################

  backup_retention_period = 7 # Number of days to keep automated backups

  ###############################
  # Parameters (applies to parameter group)
  ###############################

  parameters = {
    max_connections            = "200" # Maximum allowed DB connections
    log_min_duration_statement = "500" # Log queries slower than 500ms
  }

  ###############################
  # Aurora Settings (used only when use_aurora = true)
  ###############################

  aurora_instance_count         = 2                     # Number of Aurora instances in the cluster
  engine_cluster                = "aurora-postgresql"   # Aurora database engine
  engine_version_cluster        = "15.8"                # Aurora PostgreSQL version
  parameter_group_family_aurora = "aurora-postgresql15" # Parameter group family for Aurora

  ###############################
  # RDS Settings (used only when use_aurora = false)
  ###############################

  engine                     = "postgres"   # RDS engine (PostgreSQL)
  engine_version             = "17.2"       # PostgreSQL version for RDS
  parameter_group_family_rds = "postgres17" # Parameter group family for RDS PostgreSQL

  ###############################
  # Tags
  ###############################

  tags = {
    Environment = "dev"   # Environment tag
    Project     = "myapp" # Project identifier
  }
}
