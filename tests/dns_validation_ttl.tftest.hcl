mock_provider "aws" {}

variables {
  create_certificate          = false
  create_route53_records_only = true
  validation_method           = "DNS"
  domain_name                 = "example.test"
  subject_alternative_names   = ["*.example.test", "api.example.test"]
  zone_id                     = "Z0000000000000"
  dns_ttl                     = 90

  acm_certificate_domain_validation_options = [
    {
      domain_name           = "*.example.test"
      resource_record_name  = "_example.example.test"
      resource_record_type  = "CNAME"
      resource_record_value = "_example.acm-validations.aws"
    },
    {
      domain_name           = "api.example.test"
      resource_record_name  = "_api.api.example.test"
      resource_record_type  = "CNAME"
      resource_record_value = "_api.acm-validations.aws"
    },
  ]
}

run "overrides_only_the_selected_validation_record" {
  command = plan

  variables {
    dns_validation_ttl_by_domain = { "example.test" = 300 }
  }

  assert {
    condition = (
      tomap({ for record in aws_route53_record.validation : record.name => record.ttl }) ==
      tomap({ "_example.example.test" = 300, "_api.api.example.test" = 90 })
    )
    error_message = "The wildcard shares the example.test override, and the other record uses dns_ttl."
  }
}

run "preserves_the_fallback_without_overrides" {
  command = plan

  assert {
    condition     = toset(aws_route53_record.validation[*].ttl) == toset([90])
    error_message = "Both validation records should use the existing dns_ttl input."
  }
}
