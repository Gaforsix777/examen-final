data "oci_identity_availability_domains" "available" {
  compartment_id = var.compartment_ocid
}

data "oci_core_images" "ubuntu" {
  compartment_id           = var.compartment_ocid
  operating_system         = "Canonical Ubuntu"
  operating_system_version = "24.04"
  shape                    = var.shape
  sort_by                  = "TIMECREATED"
  sort_order               = "DESC"
}

resource "oci_core_vcn" "exam" {
  compartment_id = var.compartment_ocid
  display_name   = "examen-final-vcn"
  cidr_blocks    = ["10.60.0.0/16"]
  dns_label      = "examenfinal"
}

resource "oci_core_internet_gateway" "exam" {
  compartment_id = var.compartment_ocid
  display_name   = "examen-final-internet"
  vcn_id         = oci_core_vcn.exam.id
  enabled        = true
}

resource "oci_core_route_table" "exam" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.exam.id
  route_rules {
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_internet_gateway.exam.id
  }
}

resource "oci_core_security_list" "exam" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.exam.id
  display_name   = "examen-final-http-ssh"
  egress_security_rules {
    protocol    = "all"
    destination = "0.0.0.0/0"
  }
  ingress_security_rules {
    protocol = "6"
    source   = "0.0.0.0/0"
    tcp_options {
      min = 80
      max = 80
    }
  }
  dynamic "ingress_security_rules" {
    for_each = var.ssh_cidrs
    content {
      protocol = "6"
      source   = ingress_security_rules.value
      tcp_options {
        min = 22
        max = 22
      }
    }
  }
  ingress_security_rules {
    protocol = "1"
    source   = "0.0.0.0/0"
    icmp_options {
      type = 3
      code = 4
    }
  }
}

resource "oci_core_subnet" "exam" {
  compartment_id             = var.compartment_ocid
  vcn_id                     = oci_core_vcn.exam.id
  display_name               = "examen-final-public"
  cidr_block                 = "10.60.1.0/24"
  dns_label                  = "web"
  route_table_id             = oci_core_route_table.exam.id
  security_list_ids          = [oci_core_security_list.exam.id]
  prohibit_public_ip_on_vnic = false
}

resource "oci_core_instance" "exam" {
  compartment_id      = var.compartment_ocid
  availability_domain = data.oci_identity_availability_domains.available.availability_domains[0].name
  display_name        = "examen-final-react-ubuntu2404"
  shape               = var.shape
  source_details {
    source_type             = "image"
    source_id               = data.oci_core_images.ubuntu.images[0].id
    boot_volume_size_in_gbs = 50
  }
  create_vnic_details {
    subnet_id        = oci_core_subnet.exam.id
    assign_public_ip = true
    hostname_label   = "examenfinal"
  }
  metadata = {
    ssh_authorized_keys = var.ssh_public_key
    user_data           = base64encode(file("${path.module}/cloud-init.yml"))
  }
  lifecycle {
    ignore_changes = [source_details[0].source_id]
    precondition {
      condition     = length(data.oci_core_images.ubuntu.images) > 0
      error_message = "No hay una imagen Ubuntu 24.04 compatible en esta región."
    }
  }
}
