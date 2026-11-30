variable "zone_name" {
  description = "Домен, наприклад linkshort.example.com"
  type        = string
}

variable "records" {
  description = "Піддомен -> DNS-ім'я балансувальника ingress-nginx"
  type        = map(string)
  default     = {}
}

variable "tags" {
  type    = map(string)
  default = {}
}
