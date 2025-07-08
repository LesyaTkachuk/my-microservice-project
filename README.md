# Terraform Infrastructure Project — Lesson 5

Цей проєкт створює інфраструктуру в AWS за допомогою Terraform, використовуючи модульний підхід. До складу інфраструктури входять:

- S3 бакет і DynamoDB таблиця для бекенду Terraform
- VPC з публічними та приватними підмережами
- ECR репозиторій з автоматичним скануванням образів

---

## 📁 Структура проєкту

lesson-5/
│
├── main.tf # Підключення модулів
├── backend.tf # Налаштування бекенду для Terraform (S3 + DynamoDB)
├── outputs.tf # Загальні вихідні дані
│
├── modules/
│ ├── s3-backend/
│ │ ├── s3.tf
│ │ ├── dynamodb.tf
│ │ ├── variables.tf
│ │ └── outputs.tf
│ │
│ ├── vpc/
│ │ ├── vpc.tf
│ │ ├── routes.tf
│ │ ├── variables.tf
│ │ └── outputs.tf
│ │
│ └── ecr/
│ ├── ecr.tf
│ ├── variables.tf
│ └── outputs.tf
│
└── README.md # Документація проєкту

## ⚙️ Команди для запуску

```bash
terraform init      # Ініціалізація проєкту, встановлення модулів і бекенду
terraform plan      # Перевірка та попередній перегляд змін
terraform apply     # Застосування змін і створення ресурсів
terraform destroy   # Видалення усіх створених ресурсів
```

📦 Опис модулів

## s3-backend

Модуль для створення:

S3 бакета для зберігання Terraform стейту

DynamoDB таблиці для блокування стейту (state locking)

Використовується у backend.tf для зберігання спільного стейту інфраструктури.

## vpc

Модуль створює:

VPC з заданим CIDR блоком

Публічні та приватні підмережі

Інтернет-шлюз (Internet Gateway)

Таблиці маршрутизації для доступу до Інтернету

## ecr

Модуль створює:

ECR репозиторій для зберігання Docker образів

Включене автоматичне сканування образів на наявність вразливостей

Політика доступу, яка дозволяє публічне зчитування образів

# 🚀 Django on AWS with Helm, Docker, and Terraform - Lesson 7

This project demonstrates how to deploy a Django application on AWS using Docker, Terraform for infrastructure provisioning, and Helm for Kubernetes deployment.

---

## 🏗️ Step 1 – Provision AWS Infrastructure with Terraform

### 1.1 Disable remote backend

Temporarily comment out the contents of `backend.tf`, then run:

```bash
terraform init
terraform plan
terraform apply
```

This will create:

- An EKS (Elastic Kubernetes Service) cluster

- An ECR (Elastic Container Registry) repository

- Networking and IAM roles

You can verify resources in the AWS Console.

### 1.2 Re-enable remote backend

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
kubectl get all
```

You should see system pods like CoreDNS and kube-proxy running in the kube-system namespace.

## 🐳 Step 2 – Build and Push Docker Image to ECR

### 2.1 Build your Docker image:

From the `docker` folder:

```
docker compose build --no-cache
```

### 2.2 List Docker images:

```
docker images
```

Note the name and tag of your newly created image (e.g., my_django_app:latest).

### 2.3 Authenticate Docker with AWS ECR (navigate to ECR and click "View push commands"):

```
aws ecr get-login-password --region us-west-2 | docker login --username AWS --password-stdin <repository_url>

```

### 2.4 Tag your Docker image:

```
docker <image_name>:latest <repository_url>:latest
```

### 2.5 Push the image to ECR:

```
docker push <repository_url>:latest
```

### 2.6 Copy the image URI

You'll need the full image URL (e.g., <account_id>.dkr.ecr.us-west-2.amazonaws.com/my-django-app:latest) for your Helm chart in the next step.

## 📦 Step 3 – Deploy Django App with Helm

### 3.1 Update `django-app/values.yaml`:

Update your Helm chart with the ECR image:

```
image:
  repository: <repository_url>
  tag: latest
```

Also ensure your environment variables (especially ALLOWED_HOSTS and POSTGRES_HOST) are configured correctly in values.yaml or configMap.

### 3.2 Install the Helm chart

From the `django-app` directory:

```
helm install django-app .
```

This will create Kubernetes resources for Django, Postgres, and optionally NGINX.

### 3.3 Verify pods are running:

```
kubectl get pod -A
```

Pods should be in the Running or Completed state. If not, check logs (step 3.6).

### 3.4 Get the LoadBalancer URL

```
kubectl get svc
```

Copy the EXTERNAL-IP under your Django service. This may take a few minutes to appear (AWS LoadBalancer provisioning time).

### 3.5 Open the app

Paste the LoadBalancer URL into your browser. You should see the Django welcome page.

🕒 It may take 1–3 minutes for the LoadBalancer to become available.

### 3.6 Debug if needed:

```
kubectl logs <pod>
```

## 🧹 Extra

!!! Don't forget to destroy your AWS infrastructure:

```
terraform destroy
```
