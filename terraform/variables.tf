variable "aws_region" {
  description = "Región de AWS donde se despliega la infraestructura"
  type        = string
  default     = "us-east-1"
}

variable "name" {
  description = "Nombre del clúster EKS"
  type        = string
  default     = "online-boutique-cluster"
}

variable "kubernetes_version" {
  description = "Versión de Kubernetes del clúster EKS"
  type        = string
  default     = "1.34"
}

variable "vpc_id" {
  description = "VPC donde vive el clúster (VPC por defecto del laboratorio)"
  type        = string
  default     = "vpc-0c2aa64d55af17e01"
}

variable "subnet_ids" {
  description = "Subredes del clúster EKS (5 zonas de disponibilidad)"
  type        = list(string)
  default = [
    "subnet-06a5c887b05ee2645", # us-east-1a
    "subnet-0764d217c7650446f", # us-east-1b
    "subnet-0ee6fb9d5636ab755", # us-east-1c
    "subnet-0f2d902f0bf724a23", # us-east-1d
    "subnet-03087701c70213105", # us-east-1f (1e no soporta EKS)
  ]
}

variable "cluster_role_arn" {
  description = "Rol IAM del plano de control (creado por AWS Academy; voclabs no puede crear roles)"
  type        = string
  default     = "arn:aws:iam::785673063239:role/c233692a5878512l17577987t1w785673-LabEksClusterRole-U53Ql7C5xQwr"
}

variable "node_role_arn" {
  description = "Rol IAM de los nodos EKS Auto Mode (creado por AWS Academy)"
  type        = string
  default     = "arn:aws:iam::785673063239:role/c233692a5878512l17577987t1w785673063-LabEksNodeRole-gULA943hutmL"
}

variable "ecr_repository_prefix" {
  description = "Prefijo de los repositorios ECR"
  type        = string
  default     = "online-boutique"
}

variable "microservices" {
  description = "Microservicios con imagen propia en ECR (debe coincidir con la matriz de ci.yml)"
  type        = list(string)
  default = [
    "adservice",
    "cartservice",
    "checkoutservice",
    "currencyservice",
    "emailservice",
    "frontend",
    "loadgenerator",
    "paymentservice",
    "productcatalogservice",
    "recommendationservice",
    "reviewservice",
    "shippingservice",
    "shoppingassistantservice",
  ]
}

variable "log_retention_days" {
  description = "Dias de retencion de los CloudWatch Log Groups (plano de control EKS y aplicacion)"
  type        = number
  default     = 7
}
