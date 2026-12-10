output "instance_public_ip" {
  value = oci_core_instance.exam.public_ip
}
output "instance_id" {
  value = oci_core_instance.exam.id
}
output "application_url" {
  value = "http://${oci_core_instance.exam.public_ip}"
}
