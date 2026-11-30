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

module "rds" {
  source = "../../modules/rds"

  name                       = local.name
  vpc_id                     = module.network.vpc_id
  subnet_ids                 = module.network.private_subnet_ids
  allowed_security_group_ids = [module.eks.cluster_security_group_id]
  instance_class             = "db.t4g.micro"
  deletion_protection        = false
}

module "dns" {
  source = "../../modules/dns"

  zone_name = var.domain
  records   = var.ingress_lb_hostname == "" ? {} : { staging = var.ingress_lb_hostname }
}
