variable "region" {
  type    = string
  default = "eu-central-1"
}

variable "environment" {
  type    = string
  default = "staging"
}

variable "vpc_cidr" {
  type = string
}

variable "domain" {
  description = "Домен сервісу"
  type        = string
}

variable "ingress_lb_hostname" {
  description = "DNS-ім'я NLB ingress-nginx, порожнє до першого розгортання"
  type        = string
  default     = ""
}

variable "github_repository" {
  description = "Репозиторій, з якого GitHub Actions може розгортати в кластер"
  type        = string
  default     = "matviiozerov/linkshort"
}

variable "db_password_version" {
  description = "Збільшити, щоб згенерувати новий пароль бази (RDS і секрет оновляться разом)"
  type        = number
  default     = 1
}
