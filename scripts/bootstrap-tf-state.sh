#!/usr/bin/env bash
# One-time bootstrap for Terraform remote state.
# Run this once before the first `terraform init`.
# Requires: AWS CLI configured with admin credentials.
set -e

BUCKET_NAME="${TF_STATE_BUCKET:-cawa-terraform-state}"
TABLE_NAME="${TF_STATE_TABLE:-cawa-terraform-locks}"
REGION="${AWS_REGION:-us-east-1}"

echo "[tf-state] Creating S3 bucket: $BUCKET_NAME in $REGION"

if aws s3api head-bucket --bucket "$BUCKET_NAME" --region "$REGION" 2>/dev/null; then
  echo "[tf-state] Bucket already exists, skipping creation."
else
  if [ "$REGION" = "us-east-1" ]; then
    aws s3api create-bucket \
      --bucket "$BUCKET_NAME" \
      --region "$REGION"
  else
    aws s3api create-bucket \
      --bucket "$BUCKET_NAME" \
      --region "$REGION" \
      --create-bucket-configuration LocationConstraint="$REGION"
  fi

  aws s3api put-bucket-versioning \
    --bucket "$BUCKET_NAME" \
    --versioning-configuration Status=Enabled

  aws s3api put-bucket-encryption \
    --bucket "$BUCKET_NAME" \
    --server-side-encryption-configuration '{
      "Rules": [{
        "ApplyServerSideEncryptionByDefault": {
          "SSEAlgorithm": "AES256"
        }
      }]
    }'

  aws s3api put-public-access-block \
    --bucket "$BUCKET_NAME" \
    --public-access-block-configuration \
      "BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true"

  echo "[tf-state] S3 bucket created and secured."
fi

echo "[tf-state] Creating DynamoDB lock table: $TABLE_NAME"

if aws dynamodb describe-table --table-name "$TABLE_NAME" --region "$REGION" 2>/dev/null; then
  echo "[tf-state] DynamoDB table already exists, skipping."
else
  aws dynamodb create-table \
    --table-name "$TABLE_NAME" \
    --attribute-definitions AttributeName=LockID,AttributeType=S \
    --key-schema AttributeName=LockID,KeyType=HASH \
    --billing-mode PAY_PER_REQUEST \
    --region "$REGION"

  echo "[tf-state] DynamoDB table created."
fi

echo ""
echo "[tf-state] Done. Remote state backend is ready."
echo "  Bucket: $BUCKET_NAME"
echo "  Table:  $TABLE_NAME"
echo "  Region: $REGION"
echo ""
echo "Update infra/aws/terraform/backend.tf if you used non-default names, then run:"
echo "  cd infra/aws/terraform && terraform init"
