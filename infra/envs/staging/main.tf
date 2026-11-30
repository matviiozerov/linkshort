locals {
  name = "linkshort-${var.environment}"
}

module "network" {
  source = "../../modules/network"

  name               = local.name
  cidr               = var.vpc_cidr
  az_count           = 2
  single_nat_gateway = true
}

module "eks" {
  source = "../../modules/eks"

  name              = local.name
  vpc_id            = module.network.vpc_id
  subnet_ids        = module.network.private_subnet_ids
  public_subnet_ids = module.network.public_subnet_ids
  instance_types    = ["t4g.small"]
  node_count        = { min = 2, desired = 2, max = 3 }
}

# паролі існують лише під час apply: у state і план вони не потрапляють
ephemeral "random_password" "db" {
  length  = 32
  special = false # пароль підставляється в DATABASE_URL
}

ephemeral "random_password" "hash_salt" {
  length  = 32
  special = false
}

ephemeral "random_password" "grafana" {
  length = 24
}

module "rds" {
  source = "../../modules/rds"

  name                       = local.name
  vpc_id                     = module.network.vpc_id
  subnet_ids                 = module.network.private_subnet_ids
  allowed_security_group_ids = [module.eks.cluster_security_group_id]
  instance_class             = "db.t4g.micro"
  deletion_protection        = false
  password                   = ephemeral.random_password.db.result
  password_version           = var.db_password_version
}

module "secrets" {
  source = "../../modules/secrets"

  environment             = var.environment
  db_host                 = module.rds.address
  db_password             = ephemeral.random_password.db.result
  db_secret_version       = var.db_password_version
  hash_salt               = ephemeral.random_password.hash_salt.result
  grafana_password        = ephemeral.random_password.grafana.result
  recovery_window_in_days = 0
}

module "dns" {
  source = "../../modules/dns"

  zone_name = var.domain
  records   = var.ingress_lb_hostname == "" ? {} : { staging = var.ingress_lb_hostname }
}
