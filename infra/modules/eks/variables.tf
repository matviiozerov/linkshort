variable "name" {
  description = "Назва кластера"
  type        = string
}

variable "kubernetes_version" {
  type    = string
  default = "1.33"
}

variable "vpc_id" {
  type = string
}

variable "subnet_ids" {
  description = "Приватні підмережі для вузлів"
  type        = list(string)
}

variable "public_subnet_ids" {
  description = "Публічні підмережі, щоб control plane міг створювати балансувальники"
  type        = list(string)
}

variable "instance_types" {
  description = "Типи інстансів вузлів (Graviton, бо образ збирається і під arm64)"
  type        = list(string)
  default     = ["t4g.small"]
}

variable "node_count" {
  type = object({
    min     = number
    desired = number
    max     = number
  })
  default = { min = 2, desired = 2, max = 4 }
}

variable "admin_cidrs" {
  description = "Звідки дозволено звертатися до API кластера"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "tags" {
  type    = map(string)
  default = {}
}
