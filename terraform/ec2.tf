# =====================================================================
# ec2.tf: the three servers + the SSH key hand-off for Ansible.
# =====================================================================

# ---------------- Find the latest Ubuntu 24.04 image ----------------
# "data" = READ something that already exists in AWS (we don't create it).
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical, the company behind Ubuntu

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}
# Ubuntu images already include the SSM agent, so Session Manager works out of the box.

# ---------------- SSH key for Ansible ----------------
# 1. Generate a key pair inside Terraform
resource "tls_private_key" "ansible" {
  algorithm = "ED25519"
}

# 2. Upload the PUBLIC half to AWS; servers with key_name get it installed
resource "aws_key_pair" "ansible" {
  key_name   = "devops-ansible-key"
  public_key = tls_private_key.ansible.public_key_openssh
}

# 3. Store the PRIVATE half encrypted in SSM Parameter Store (controller reads it)
resource "aws_ssm_parameter" "ansible_key" {
  name  = "/devops/ansible/private-key"
  type  = "SecureString" # encrypted at rest
  value = tls_private_key.ansible.private_key_openssh
}

# ---------------- Web server (public subnet) ----------------
resource "aws_instance" "web" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.public.id
  private_ip             = "10.0.0.5" # fixed IP from the brief
  vpc_security_group_ids = [aws_security_group.public.id]
  iam_instance_profile   = aws_iam_instance_profile.web.name
  key_name               = aws_key_pair.ansible.key_name # lets the controller SSH in

  tags = {
    Name = "devops-web-server"
  }
}

# Elastic IP = a public IP that stays the same while the server exists.
# Cloudflare's A record (step 11) points here.
resource "aws_eip" "web" {
  domain   = "vpc"
  instance = aws_instance.web.id

  tags = {
    Name = "devops-web-eip"
  }
}

# ---------------- Ansible controller (private subnet) ----------------
resource "aws_instance" "controller" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.private.id
  private_ip             = "10.0.0.135"
  vpc_security_group_ids = [aws_security_group.private.id]
  iam_instance_profile   = aws_iam_instance_profile.controller.name
  # no key_name: nobody SSHes INTO the controller; we use Session Manager

  # Startup script (user_data): runs ONCE, as root, on first boot.
  user_data_replace_on_change = true # if this script changes, rebuild the server
  user_data                   = <<-EOF
    #!/bin/bash
    # Log everything to /var/log/cloud-init-output.log, and stop on the first error
    set -euxo pipefail
    export DEBIAN_FRONTEND=noninteractive

    # 1. Install Ansible and git.
    #    The Ubuntu mirror sometimes answers "503", so retry up to 5 times.
    for attempt in 1 2 3 4 5; do
      apt-get update && apt-get install -y ansible git && break
      sleep 20
    done

    # 2. Install the AWS CLI (needed to read the key and to log in to ECR)
    snap install aws-cli --classic

    # 3. Download the Ansible private key from Parameter Store
    #    (tee is used because the snap aws CLI misbehaves with a plain ">" redirect)
    install -d -m 700 -o ubuntu -g ubuntu /home/ubuntu/.ssh
    /snap/bin/aws ssm get-parameter --region ap-southeast-1 \
      --name "${aws_ssm_parameter.ansible_key.name}" \
      --with-decryption --query Parameter.Value --output text \
      | tee /home/ubuntu/.ssh/id_ed25519 > /dev/null
    chmod 600 /home/ubuntu/.ssh/id_ed25519
    chown ubuntu:ubuntu /home/ubuntu/.ssh/id_ed25519

    # 4. Clone YOUR project so the playbooks are ready (repo must be public + pushed)
    sudo -u ubuntu git clone https://github.com/akbar-nazli5432/devops-bootcamp-project.git \
      /home/ubuntu/devops-bootcamp-project
  EOF

  # The script needs the internet (via NAT) and the key permission to exist first
  depends_on = [aws_nat_gateway.ngw, aws_iam_role_policy.controller_read_key]

  tags = {
    Name = "devops-ansible-controller"
  }
}

# ---------------- Monitoring server (private subnet) ----------------
resource "aws_instance" "monitoring" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = "t3.small" # Prometheus + Grafana need ~2 GB RAM
  subnet_id              = aws_subnet.private.id
  private_ip             = "10.0.0.136"
  vpc_security_group_ids = [aws_security_group.private.id]
  iam_instance_profile   = aws_iam_instance_profile.monitoring.name
  key_name               = aws_key_pair.ansible.key_name

  depends_on = [aws_nat_gateway.ngw] # needs internet to install things later

  tags = {
    Name = "devops-monitoring-server"
  }
}