resource "aws_s3_bucket" "myBucket" {
    bucket = "my-common-state-remote-backups-54321"
    force_destroy = true

    tags = {
      Name = "Common-state-file-bucket"
    }
  
}