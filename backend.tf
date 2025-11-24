# terraform {
#   backend "s3" {
#     bucket         = "terraform-state-bucket-oleksandra-001001"# Назва S3-бакета
#     key            = "devops-project/terraform.tfstate"   # Шлях до файлу стейту
#     region         = "us-west-2"                    # Регіон AWS
#     dynamodb_table = "terraform-locks"              # Назва таблиці DynamoDB
#     encrypt        = true                           # Шифрування файлу стейту
#   }
# }