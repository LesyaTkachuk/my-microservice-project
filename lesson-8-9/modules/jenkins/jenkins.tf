resource "kubernetes_storage_class_v1" "ebs_sc" {
  metadata {
    name = "ebs-sc"
    annotations = {
      "storageclass.kubernetes.io/is-default-class" = "true"
    }
  }

  storage_provisioner = "ebs.csi.aws.com"

  reclaim_policy       = "Delete"
  volume_binding_mode  = "WaitForFirstConsumer"

  parameters = {
    type = "gp3"
  }
}
resource "kubernetes_namespace" "jenkins" {
  metadata {
    name = "jenkins"
  }
}


resource "kubernetes_service_account" "jenkins_sa" {
  metadata {
    name      = "jenkins-sa"
    namespace = "jenkins"
    annotations = {
      "eks.amazonaws.com/role-arn" = aws_iam_role.jenkins_kaniko_role.arn
    }
  }
  depends_on = [kubernetes_namespace.jenkins]
}

resource "aws_iam_role" "jenkins_kaniko_role" {
  name = "${var.cluster_name}-jenkins-kaniko-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Effect = "Allow",
        Principal = {
          Federated = var.oidc_provider_arn
        },
        Action = "sts:AssumeRoleWithWebIdentity",
        Condition = {
          StringEquals = {
            "${replace(var.oidc_provider_url, "https://", "")}:sub" = "system:serviceaccount:jenkins:jenkins-sa"
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy" "jenkins_ecr_policy" {
  name = "${var.cluster_name}-jenkins-kaniko-ecr-policy"
  role = aws_iam_role.jenkins_kaniko_role.id

  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Effect = "Allow",
        Action = [
          "ecr:GetAuthorizationToken",
          "ecr:BatchCheckLayerAvailability",
          "ecr:PutImage",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload",
          "ecr:DescribeRepositories"
        ],
        Resource = "*"
      }
    ]
  })
}

# data "template_file" "jenkins_values" {
#   template = file("${path.module}/values.yaml.tpl")
#   vars = {
#     username = var.jenkins_username
#     password = var.jenkins_password
#   }
# }



# resource "helm_release" "jenkins" {
#   name             = "jenkins"
#   namespace        = "jenkins"
#   chart      = "${path.module}/jenkins-5.0.16.tgz"
#   # repository       = "https://charts.jenkins.io"
#   # chart            = "jenkins"
#   version          = "5.0.16"
#   create_namespace = false

#   values = [
#     data.template_file.jenkins_values.rendered
#   ]
# }

locals {
  rendered_jenkins_values = templatefile("${path.module}/values.yaml.tpl", {
    username = var.github_username
    password = var.github_password
  })
}

# 1. Generate file to disk
resource "null_resource" "write_jenkins_values" {
  provisioner "local-exec" {
    command = <<EOT
cat > ${path.module}/generated-values.yaml <<EOF
${replace(local.rendered_jenkins_values, "$", "\\$")}
EOF
EOT
  }

  triggers = {
    always_run = timestamp()
  }
}

# 2. Use in-memory values in Helm (don't read from file)
resource "helm_release" "jenkins" {
  depends_on       = [null_resource.write_jenkins_values]
  name             = "jenkins"
  namespace        = "jenkins"

  repository       = "https://charts.jenkins.io"
  chart            = "jenkins"
  version          = "5.0.16"

  create_namespace = false
  values           = [ local.rendered_jenkins_values ]
  timeout          = 600
}