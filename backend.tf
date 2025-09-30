terraform {
  backend "s3" {
    bucket         = "testdev-tfstate"
    key            = "3-tier/terraform.tfstate"
    region         = "ap-south-1"
    dynamodb_table = "3-tier-tfstate-table"
    encrypt        = true
  }
}