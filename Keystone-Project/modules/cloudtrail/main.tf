resource "aws_s3_bucket" "cloud_trail_bucket" {
  # checkov:skip=CKV_AWS_144:Single-region lab environment; cross-region replication omitted to control cost
  # checkov:skip=CKV2_AWS_62:S3 event notifications not required; CloudTrail streams directly to CloudWatch Logs
  # checkov:skip=CKV_AWS_18:Dedicated S3 access logging bucket omitted in single-account lab to avoid log-bucket sprawl
  bucket = "cloudtrail-bucket-${var.account_id}"
}

resource "aws_s3_bucket_public_access_block" "cloudtrail_s3_block" {
  bucket                  = aws_s3_bucket.cloud_trail_bucket.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "cloudtrail_s3_versioning" {
  bucket = aws_s3_bucket.cloud_trail_bucket.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "cloudtrail_s3_encryption" {
  bucket = aws_s3_bucket.cloud_trail_bucket.id

  rule {
    apply_server_side_encryption_by_default {
      kms_master_key_id = var.kms_key_arn
      sse_algorithm     = "aws:kms"
    }
  }
}

resource "aws_s3_bucket_policy" "cloud_trail_s3_policy" {
  bucket = aws_s3_bucket.cloud_trail_bucket.id
  policy = data.aws_iam_policy_document.allow_cloudtrail_access.json

}

data "aws_region" "current" {
}

data "aws_iam_policy_document" "allow_cloudtrail_access" {
  statement {
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }
    actions   = ["s3:GetBucketAcl"]
    resources = ["arn:aws:s3:::${aws_s3_bucket.cloud_trail_bucket.id}"]
    condition {
      test     = "StringEquals"
      variable = "aws:SourceArn"
      values   = ["arn:aws:cloudtrail:${data.aws_region.current.region}:${var.account_id}:trail/landing-zone-trail"]

    }
  }

  statement {
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }
    actions   = ["s3:PutObject"]
    resources = ["arn:aws:s3:::${aws_s3_bucket.cloud_trail_bucket.id}/AWSLogs/${var.account_id}/*"]
    condition {
      test     = "StringEquals"
      variable = "s3:x-amz-server-side-encryption"
      values   = ["aws:kms"]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:SourceArn"
      values   = ["arn:aws:cloudtrail:${data.aws_region.current.region}:${var.account_id}:trail/landing-zone-trail"]
    }
    condition {
      test     = "StringEquals"
      variable = "s3:x-amz-acl"
      values   = ["bucket-owner-full-control"]
    }
  }
}
resource "aws_cloudwatch_log_group" "cloudtrail_logs" {
  name              = "/aws/cloudtrail/landing-zone"
  retention_in_days = 365
  kms_key_id        = var.kms_key_arn
}

resource "aws_iam_role" "cloudwatch_role" {
  name               = "cloudwatch_role"
  assume_role_policy = data.aws_iam_policy_document.cloudtrail_trust_policy.json
}
data "aws_iam_policy_document" "cloudwatch_permissions" {
  statement {
    effect    = "Allow"
    resources = ["${aws_cloudwatch_log_group.cloudtrail_logs.arn}:*"]
    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents"
    ]
  }
}
data "aws_iam_policy_document" "cloudtrail_trust_policy" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["cloudtrail.amazonaws.com"]
    }
  }
}

resource "aws_iam_role_policy" "cloudwatch_policy" {
  name   = "cloudwatch_policy"
  policy = data.aws_iam_policy_document.cloudwatch_permissions.json
  role   = aws_iam_role.cloudwatch_role.id
}
resource "aws_cloudtrail" "landing_zone_trail" {
  # checkov:skip=CKV_AWS_252:Alerting handled via CloudWatch metric filters and alarms rather than per-delivery CloudTrail SNS notifications
  depends_on                    = [aws_s3_bucket_policy.cloud_trail_s3_policy]
  name                          = "landing-zone-trail"
  s3_bucket_name                = aws_s3_bucket.cloud_trail_bucket.id
  is_multi_region_trail         = true
  include_global_service_events = true
  enable_log_file_validation    = true
  kms_key_id                    = var.kms_key_arn
  cloud_watch_logs_group_arn    = "${aws_cloudwatch_log_group.cloudtrail_logs.arn}:*"
  cloud_watch_logs_role_arn     = aws_iam_role.cloudwatch_role.arn
}

resource "aws_s3_bucket_lifecycle_configuration" "cloudtrail_lifecycle" {
  bucket = aws_s3_bucket.cloud_trail_bucket.id

  rule {
    id     = "cloudtrail-log-retention"
    status = "Enabled"
    filter {}

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }

    expiration {
      days = 365
    }
  }
}