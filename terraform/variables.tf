variable "region" {
  type    = string
  default = "ap-southeast-1"
}

variable "instance_type" {
  type    = string
  default = "t2.micro"
}

variable "owner" {
  type    = string
  default = "Tom Everson"
}

variable "public_key_path" {
  description = "Public half of the key Jenkins uses to SSH in."
  type        = string
  default     = "~/.ssh/cs406-ec2.pub"
}

variable "ssh_cidrs" {
  description = "Who may reach tcp/22. Jenkins deploys over SSH, so it must be included."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}
