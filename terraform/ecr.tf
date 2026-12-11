# =====================================================================
# ecr.tf: a PRIVATE Docker image repository (like Docker Hub, but yours).
# The controller pushes the Ship image here; the web server pulls it.
# =====================================================================
resource "aws_ecr_repository" "app" {
  name                 = "devops-bootcamp/final-project-akbar" # name from the brief
  image_tag_mutability = "MUTABLE"                             # allow re-using a tag like "v1"
  force_delete         = true                                  # let "terraform destroy" delete it even with images inside

  # Scan each pushed image for known security problems (free, nice to have)
  image_scanning_configuration {
    scan_on_push = true
  }

  tags = {
    Name = "final-project-akbar"
  }
}