resource "aws_s3_bucket" "myModuleBucket" {
    bucket = "${var.env}-bucket-infra-app-021"


    tags = {
      Name = var.env
    }

    
  
}

resource "aws_s3_bucket_public_access_block" "myModuleBucket" {
  bucket = aws_s3_bucket.myModuleBucket.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}