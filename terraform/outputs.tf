output "public_ip" {
  value = aws_instance.app.public_ip
}

output "app_url" {
  value = "http://${aws_instance.app.public_ip}:4444/"
}

output "ssh" {
  value = "ssh -i ~/.ssh/cs406-ec2 ubuntu@${aws_instance.app.public_ip}"
}
