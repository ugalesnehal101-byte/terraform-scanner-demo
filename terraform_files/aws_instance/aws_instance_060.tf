resource "aws_route_table" "private_rt" {
  vpc_id = aws_vpc.main.id
}

resource "aws_route" "private_to_vpn" {
  route_table_id            = aws_route_table.private_rt.id
  destination_cidr_block    = var.aws_destination_cidr_block
  network_interface_id      = aws_instance.openvpn_server.primary_network_interface_id
}

resource "aws_route_table_association" "private_assoc" {
  subnet_id      = aws_subnet.private.id
  route_table_id = aws_route_table.private_rt.id
}