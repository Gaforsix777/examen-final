variable "region" {
  type    = string
  default = "sa-saopaulo-1"
}
variable "compartment_ocid" {
  type = string
}
variable "ssh_public_key" {
  type        = string
  description = "Clave pública derivada de la clave SSH exclusiva del examen."
}
variable "ssh_cidrs" {
  type = set(string)
  validation {
    condition     = length(var.ssh_cidrs) > 0 && alltrue([for cidr in var.ssh_cidrs : can(cidrnetmask(cidr)) && cidr != "0.0.0.0/0"])
    error_message = "SSH requiere al menos un CIDR IPv4 específico."
  }
}
variable "shape" {
  type    = string
  default = "VM.Standard.E2.1.Micro"
}
