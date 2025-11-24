# 🚀  PostgreSQL or Aurora Cluster launching using Terraform — Lesson 10

This project provisions infrastructure on AWS using Terraform with a modular architecture.
The infrastructure includes the following components:

 - S3 bucket and DynamoDB table used as the remote backend for Terraform state management

 - VPC with public and private subnets, route tables, and internet/NAT gateways

 - ECR repository with automatic container image scanning

 - EKS cluster as the Kubernetes environment for workloads

 - Jenkins for CI/CD pipeline execution (image building, automation, and deployments)

 - ArgoCD for GitOps-based continuous delivery and application synchronization

 - Helm for packaging and deploying Kubernetes applications

 - RDS for RDB or Aurora Cluster creation

---

## 🏗️ Step 1 – Provision AWS Infrastructure with Terraform

### 1.1 Disable remote backend

Temporarily comment out the contents of `backend.tf`, then run:

```bash
terraform init
terraform plan
terraform apply
```

### 1.2 Provide secrets

When running `terraform plan` or `terraform apply` you will be asking to provide github credentials to the github account where both repos used in this project are used. So you have to enter them. It will generate  Jenkins and ArgoCd values.yaml files with correct credentials and not expose them into the code.

![enter credentials image](images/enter-credentials.png)

This will create:

- An EKS (Elastic Kubernetes Service) cluster

- An ECR (Elastic Container Registry) repository

- Networking and IAM roles

- PostgreSQL or Aurora Cluster


You can verify resources in the AWS Console.

### 1.3 Re-enable remote backend

Uncomment the backend.tf file and reinitialize:

```
terraform init
```

This links your state to the configured remote backend (S3, etc.).

### 1.3. Connect to the EKS cluster

```
aws eks update-kubeconfig --region us-west-2 --name <cluster_name>
```

### 1.4 Verify the connection

```
kubectl get all --all-namespaces
```

You should see system pods like CoreDNS and kube-proxy running in the kube-system namespace.

## 📦 Step 2 – Database creation

We created reusable module `rds` which can be used to create either RDB or Aurora cluster depending only on provided variables. In both cases DB Subnet Group, Security Group and Parameter Group are created. We can easily define engine, engine_version, instance_class, multi_az through variables in `main.tf` file.

### 2.1. PostgreSQL creation

To create PostgresSql database just set `use_aurora = false` in `main.tf` file. 

![postgresql db](images/postgresql-db.png)
![postgresql db details](images/postgresql-db-details.png)

### 2.1. Aurora Cluster creation

To create PostgresSql database just set `use_aurora = true` in `main.tf` file. 

![aurora-cluster](images/aurora-cluster.png)

## 🐳 Step 3 – Jenkins and ArgoCD

### 3.1 Jenkins UI:

To get path to the Jenkins UI:

```
kubectl get services -n jenkins
```

To get credentials to Jenkins UI:

```
```

Copy externalIP address and open it in your browser. After successful login you should see Jenkins jobs.

![jenkins ui](images/jenkins-login.png)
![jenkins jobs](images/jenkins-jobs.png)



### 3.2 ArgoCD UI:

To get path to the ArgoCD UI:

```
kubectl get services -n argocd
```

Username is admin, to get password run the next command:

```
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d
```

Copy externalIP address and open it in your browser. After successful login you should see example-app application in healthy status:

![argoCD login page](images/argocd-login.png)
![argoCD applications](images/argo-cd-applications.png)


## 📦 Step 4 – CI/CD pipeline

### 4.1 Build Docker Image

In Jenkins you are able to see seed-job which builds docker image and pushes it to ECR. Push Build now button to start execution.

![jenkins-job-start](images/jenkins-seed-job.png)

Now you can visit a created ECR and check that image is successfully downloaded to it. This will trigger the version of our chart to be updated. ArgoCD will automatically catch this update and start application update and deploys it to the cluster.

## 🧹 Extra

!!! Don't forget to destroy your AWS infrastructure:

```
terraform destroy
```
