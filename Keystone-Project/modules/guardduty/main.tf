resource "aws_guardduty_detector" "landing_zone_guardduty" {
  # checkov:skip=CKV2_AWS_3:Single-account lab; AWS Organizations delegated GuardDuty admin is planned in Track 1 Step 5
  enable = true
  datasources {
    s3_logs {
      enable = true
    }
    kubernetes {
      audit_logs {
        enable = false
      }
    }
    malware_protection {
      scan_ec2_instance_with_findings {
        ebs_volumes {
          enable = true
        }
      }
    }
  }
}