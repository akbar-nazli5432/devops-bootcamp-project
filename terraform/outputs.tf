# =====================================================================
# outputs.tf: printed after "terraform apply", and any time with
# "terraform output". Saves you hunting through the console.
# =====================================================================
output "web_public_ip" {
  description = "Elastic IP of the web server (Cloudflare A record points here)"
  value       = aws_eip.web.public_ip
}

output "instance_ids" {
  description = "Use with: aws ssm start-session --target <id>"
  value = {
    web        = aws_instance.web.id
    controller = aws_instance.controller.id
    monitoring = aws_instance.monitoring.id
  }
}

output "ecr_url" {
  description = "Where the controller pushes the app image"
  value       = aws_ecr_repository.app.repository_url
}