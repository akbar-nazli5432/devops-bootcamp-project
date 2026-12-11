# ---------------- Public SG: for the web server 
resource "aws_security_group" "public" {
  name        = "devops-public-sg" # the name AWS shows (rubric checks this)
  description = "Web server: HTTP, node_exporter, SSH from VPC"
  vpc_id      = aws_vpc.main.id # belongs to our VPC from step 3


  ingress {
    description = "HTTP from anywhere"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] # 0.0.0.0/0 = every IP address
  }


  ingress {
    description = "node_exporter from monitoring server only"
    from_port   = 9100
    to_port     = 9100
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.136/32"] # /32 = exactly ONE address
  }


  ingress {
    description = "SSH from inside the VPC"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [aws_vpc.main.cidr_block] # = "10.0.0.0/24", read from the VPC itself
  }


  egress {
    description = "All outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1" # "-1" = all protocols
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "devops-public-sg"
  }
}


resource "aws_security_group" "private" {
  name        = "devops-private-sg"
  description = "Private servers: SSH from VPC only"
  vpc_id      = aws_vpc.main.id


  ingress {
    description = "SSH from inside the VPC"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [aws_vpc.main.cidr_block]
  }


  egress {
    description = "All outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "devops-private-sg"
  }
}