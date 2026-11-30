variable "environment" {
  type = string
}

variable "db_host" {
  type = string
}

variable "db_port" {
  type    = number
  default = 5432
}

variable "db_name" {
  type    = string
  default = "linkshort"
}

variable "db_username" {
  type    = string
  default = "linkshort"
}

variable "db_password" {
  type      = string
  ephemeral = true
}

variable "db_secret_version" {
  description = "Збільшити, щоб записати новий пароль або адресу бази"
  type        = number
  default     = 1
}

variable "hash_salt" {
  type      = string
  ephemeral = true
}

variable "app_secret_version" {
  description = "Збільшити, щоб змінити сіль (зламає підрахунок унікальних відвідувачів)"
  type        = number
  default     = 1
}

variable "grafana_password" {
  type      = string
  ephemeral = true
}

variable "recovery_window_in_days" {
  description = "0 видаляє секрет одразу (staging), 7-30 дають час відновити (production)"
  type        = number
  default     = 7
}
