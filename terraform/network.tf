
# vpc
resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/24" # 256 addresses: 10.0.0.0 – 10.0.0.255
  enable_dns_support   = true          # servers can resolve names (needed for SSM and apt)
  enable_dns_hostnames = true          # servers get DNS names like ip-10-0-0-5...

  tags = {
    Name = "devops-vpc"
  }
}

# Two subnets split the VPC in half
# /25 = 128 addresses each. Public gets the first half, private the second.
resource "aws_subnet" "public" {
  vpc_id            = aws_vpc.main.id # "put this subnet inside the VPC above"
  cidr_block        = "10.0.0.0/25"   # 10.0.0.0   – 10.0.0.127  (web server .5 lives here)
  availability_zone = "ap-southeast-1a"

  tags = {
    Name = "devops-public-subnet"
  }
}

resource "aws_subnet" "private" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.0.128/25" # 10.0.0.128 – 10.0.0.255 (.135 and .136 live here)
  availability_zone = "ap-southeast-1a"

  tags = {
    Name = "devops-private-subnet"
  }
}

#Internet Gateway (front door of the VPC) 
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "devops-igw"
  }
}

# NAT Gateway (one-way exit for the private subnet)

resource "aws_eip" "nat" {
  domain = "vpc"

  tags = {
    Name = "devops-ngw-eip"
  }
}

resource "aws_nat_gateway" "ngw" {
  allocation_id = aws_eip.nat.id       # use the Elastic IP above
  subnet_id     = aws_subnet.public.id # NAT must sit in the PUBLIC subnet to reach the IGW

  tags = {
    Name = "devops-ngw"
  }


}

# Route tables

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = {
    Name = "devops-public-route"
  }
}

# Private: anything going to the internet → NAT Gateway (out only, never in)
resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.ngw.id
  }

  tags = {
    Name = "devops-private-route"
  }
}

#  Attach each route table to its subnet

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "private" {
  subnet_id      = aws_subnet.private.id
  route_table_id = aws_route_table.private.id
}