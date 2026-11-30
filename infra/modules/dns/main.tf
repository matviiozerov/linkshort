resource "aws_route53_zone" "this" {
  name = var.zone_name
  tags = var.tags
}

# адреса NLB з'являється лише після встановлення ingress-nginx, тому записи додаються другим apply
resource "aws_route53_record" "ingress" {
  for_each = var.records
  zone_id  = aws_route53_zone.this.zone_id
  name     = "${each.key}.${var.zone_name}"
  type     = "CNAME"
  ttl      = 300
  records  = [each.value]
}
