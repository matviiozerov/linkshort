variable "name" {
  description = "Префікс назв ресурсів, наприклад linkshort-staging"
  type        = string
}

variable "cidr" {
  description = "CIDR мережі VPC"
  type        = string
  default     = "10.20.0.0/16"
}

variable "az_count" {
  description = "Скільки зон доступності використовувати (EKS вимагає щонайменше 2)"
  type        = number
  default     = 2

  validation {
    condition     = var.az_count >= 2
    error_message = "EKS потребує підмереж щонайменше у двох зонах доступності."
  }
}

variable "single_nat_gateway" {
  description = "Один NAT на всі зони: дешевше, але без відмовостійкості (для staging)"
  type        = bool
  default     = true
}

variable "tags" {
  type    = map(string)
  default = {}
}
