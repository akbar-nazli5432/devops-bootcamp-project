


locals {
  ec2_trust = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

# ---------------- Web server role ----------------
resource "aws_iam_role" "web" {
  name               = "devops-web-role"
  assume_role_policy = local.ec2_trust
}

# SSM: lets you open a shell with Session Manager (no SSH from the internet)
resource "aws_iam_role_policy_attachment" "web_ssm" {
  role       = aws_iam_role.web.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# ECR read-only: the web server can PULL the app image, never push
resource "aws_iam_role_policy_attachment" "web_ecr" {
  role       = aws_iam_role.web.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}

resource "aws_iam_instance_profile" "web" {
  name = "devops-web-profile"
  role = aws_iam_role.web.name
}

# ---------------- Controller role ----------------
resource "aws_iam_role" "controller" {
  name               = "devops-controller-role"
  assume_role_policy = local.ec2_trust
}

resource "aws_iam_role_policy_attachment" "controller_ssm" {
  role       = aws_iam_role.controller.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# ECR PowerUser: the controller builds the image and PUSHES it
resource "aws_iam_role_policy_attachment" "controller_ecr" {
  role       = aws_iam_role.controller.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryPowerUser"
}

# Allow reading exactly ONE secret: the Ansible private key (see ec2.tf)
resource "aws_iam_role_policy" "controller_read_key" {
  name = "read-ansible-key"
  role = aws_iam_role.controller.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = "ssm:GetParameter"
      Resource = aws_ssm_parameter.ansible_key.arn # only this one parameter
    }]
  })
}

resource "aws_iam_instance_profile" "controller" {
  name = "devops-controller-profile"
  role = aws_iam_role.controller.name
}

# ---------------- Monitoring role ----------------
resource "aws_iam_role" "monitoring" {
  name               = "devops-monitoring-role"
  assume_role_policy = local.ec2_trust
}

resource "aws_iam_role_policy_attachment" "monitoring_ssm" {
  role       = aws_iam_role.monitoring.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "monitoring" {
  name = "devops-monitoring-profile"
  role = aws_iam_role.monitoring.name
}