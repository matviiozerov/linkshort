variable "name" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "subnet_ids" {
  description = "Приватні підмережі, база назовні не доступна"
  type        = list(string)
}

variable "allowed_security_group_ids" {
  description = "Групи безпеки, яким дозволено підключатися до PostgreSQL"
  type        = list(string)
}

variable "password" {
  type      = string
  ephemeral = true
}

variable "password_version" {
  description = "Збільшити разом з db_secret_version у модулі secrets, щоб змінити пароль"
  type        = number
  default     = 1
}

variable "instance_class" {
  type    = string
  default = "db.t4g.micro"
}

variable "allocated_storage" {
  type    = number
  default = 20
}

variable "engine_version" {
  type    = string
  default = "16"
}

variable "multi_az" {
  type    = bool
  default = false
}

variable "deletion_protection" {
  description = "Для production true, щоб terraform destroy не стер базу"
  type        = bool
  default     = false
}

variable "tags" {
  type    = map(string)
  default = {}
}
