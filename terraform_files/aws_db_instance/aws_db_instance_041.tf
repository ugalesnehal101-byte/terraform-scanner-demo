
resource "aws_launch_template" "lt_081fedbedfdf28c3b" {
  tags = {
    "eks:cluster-name"   = "EFICAR-CLUSTER"
    "eks:nodegroup-name" = "EFICAR-PRODUCTION-GROUP"
  }

  tags_all = {
    "eks:cluster-name"   = aws_eks_cluster.eficar_cluster.id
    "eks:nodegroup-name" = "EFICAR-PRODUCTION-GROUP"
  }

  block_device_mappings {
    device_name = "/dev/xvda"
    ebs {
      delete_on_termination = aws_vpc.eficar_eks_vpc.enable_dns_support
      volume_size           = 20
      volume_type           = "gp3"
    }

  }

  default_version = 1
  iam_instance_profile {
    name = "eks-9aca5d19-8275-db04-a39c-1d33bad5fd20"
  }

  image_id      = "ami-0607f8c9309a68c95"
  instance_type = "t3a.xlarge"
  metadata_options {
    http_put_response_hop_limit = 1
    http_tokens                 = "required"
    instance_metadata_tags      = "disabled"
  }

  name = aws_iam_instance_profile.eks_9aca5d19_8275_db04_a39c_1d33bad5fd20.id
  network_interfaces {
    security_groups = [aws_security_group.eks_cluster_sg_eficar_cluster_1745541113.id]
  }

  user_data = "TUlNRS1WZXJzaW9uOiAxLjAKQ29udGVudC1UeXBlOiBtdWx0aXBhcnQvbWl4ZWQ7IGJvdW5kYXJ5PSIvLyIKCi0tLy8KQ29udGVudC1UeXBlOiBhcHBsaWNhdGlvbi9ub2RlLmVrcy5hd3MKCi0tLQphcGlWZXJzaW9uOiBub2RlLmVrcy5hd3MvdjFhbHBoYTEKa2luZDogTm9kZUNvbmZpZwpzcGVjOgogIGNsdXN0ZXI6CiAgICBhcGlTZXJ2ZXJFbmRwb2ludDogaHR0cHM6Ly9GMjFGQjQ2MDg1M0Y2MjE4QzdGODM3OTdBNEZCN0FCRC5ncjcuYXAtbm9ydGhlYXN0LTIuZWtzLmFtYXpvbmF3cy5jb20KICAgIGNlcnRpZmljYXRlQXV0aG9yaXR5OiBMUzB0TFMxQ1JVZEpUaUJEUlZKVVNVWkpRMEZVUlMwdExTMHRDazFKU1VSQ1ZFTkRRV1V5WjBGM1NVSkJaMGxKVG1wdFduaExRMUI2YmsxM1JGRlpTa3R2V2tsb2RtTk9RVkZGVEVKUlFYZEdWRVZVVFVKRlIwRXhWVVVLUVhoTlMyRXpWbWxhV0VwMVdsaFNiR042UVdWR2R6QjVUa1JCTkUxcVdYbE5lbEY1VFdwc1lVWjNNSHBPUkVFMFRXcFJlVTE2VVROTmFteGhUVUpWZUFwRmVrRlNRbWRPVmtKQlRWUkRiWFF4V1cxV2VXSnRWakJhV0UxM1oyZEZhVTFCTUVkRFUzRkhVMGxpTTBSUlJVSkJVVlZCUVRSSlFrUjNRWGRuWjBWTENrRnZTVUpCVVVSRGJIZFFZblFyU0Zsck1VTlFVUzkxTlVOUmRUQTJVR2N4VDJGclZsZFhSMmhzZGs0NVpuUlBhbGt3WkhrMFUxaFZLekZKV0RkcmRERUtjWEZEWVZOS1VFYzJTQ3RuZVhnNFJYcDFkRlZOWldvd1JFeEhRekJvT1RGdlowOWtjVUYxYkhSNlpFc3pTVFF4Vm1saFdEQXpibXB4T1hoSmJrTlFNZ3B4YzBjeWFtUm5TRUl5WWxOTE1WZDZXRTVKUVdnMVJsTmpUVUkxWWxsSk9ITkJORzVsVVNzeVNFbzFhSEZFUTNCM1pqRkZkUzlGWVdKWmVpOWxia05NQ2tSeGVUSmtNMnh5WTNCUGVXbEVjbEl3U0VoclJrMXdSbEp2ZEdwbVMyYzVaMjloV0U1NVFUazJOelp1U25SUFYweEdMMjQ0Tlc1a2JVaFdTM0JXZVUwS2NYUm9MMmhrTlVseGQxcFJZVFpHVWpjNFoxaDZLMGxKV1hoSFEyUTBOaTlvUm1oMFZtaFBZeXRzVTBaNWNHaGpWVXBVVVc5R2JFSk5kVE5aZWxOaE1RcHhWMHhVVlRBNFJIRnJVa2NyUTJKM04zWkRNamhpVjFObVJqbFFRV2ROUWtGQlIycFhWRUpZVFVFMFIwRXhWV1JFZDBWQ0wzZFJSVUYzU1VOd1JFRlFDa0puVGxaSVVrMUNRV1k0UlVKVVFVUkJVVWd2VFVJd1IwRXhWV1JFWjFGWFFrSlRORVpEWkZod1VYRnBRelFyUlVsQ2IxTndibVF6UlZBeVlYcEVRVllLUW1kT1ZraFNSVVZFYWtGTloyZHdjbVJYU214amJUVnNaRWRXZWsxQk1FZERVM0ZIVTBsaU0wUlJSVUpEZDFWQlFUUkpRa0ZSUTI5eGNGRmlOV1YzWmdwWWRFaE9aMlJPTjA5Sk9XNXpSMkZSTTB0b1UweHBURFp1WVZWTlRtRnBiRUUxYTJGRFRtdFlVelZLVERsdWQwTjJRM1Y2VTJGa1dEbFVaMEpQZFZOdENrVlJjak51WWxWa1VWZDVVMFJIV0V4S2FtdDBka1EwZG01UlkyYzJNMlZQV1ZJNGJXcG5iVWgyVlU1YVZYZEhSVmMxYWxKdlNXcG1OR2h1YzA5MWVsSUtaSHB1YzNoV2ExWjNaa1ExT0VKc1FUSmpRbmRuT1RsbVNTOWtObGw2TlhWUU1rTkhURXB4ZEVkQldVdHdXbGx6YVVjeFl6RTJiREJST1dScmJVUTJlUXB6Y1ZaSU5rRkViVWhFYVcxbFEyWk9OSFp1Y0djd1FYb3dVVE40WWpWeGVWQkVUVUYxYjJWeVpXd3hWSGM1T1dwUFNFWjVXSFU1YzFCS1dqTXZWbEJ2Q2s1UWNXbFJRM0F2U2pkQ1JEZExVRkowZW1sMFQwSm5TRFpFUVRaVk1HSkdMMjVVWTNGSlkyTlFMMk55TlV4WWVWYzFhbmxhWTJGUEwyeFVkRFZ3V0RZS1UycFlRMFJ3VUV4c2VVUTJDaTB0TFMwdFJVNUVJRU5GVWxSSlJrbERRVlJGTFMwdExTMEsKICAgIGNpZHI6IDEwLjAuMC4wLzE2CiAgICBuYW1lOiBFRklDQVItQ0xVU1RFUgogIGt1YmVsZXQ6CiAgICBjb25maWc6CiAgICAgIG1heFBvZHM6IDU4CiAgICAgIGNsdXN0ZXJETlM6CiAgICAgIC0gMTAuMC4wLjEwCiAgICBmbGFnczoKICAgIC0gIi0tbm9kZS1sYWJlbHM9ZWtzLmFtYXpvbmF3cy5jb20vbm9kZWdyb3VwLWltYWdlPWFtaS0wNjA3ZjhjOTMwOWE2OGM5NSxla3MuYW1hem9uYXdzLmNvbS9jYXBhY2l0eVR5cGU9T05fREVNQU5ELGVrcy5hbWF6b25hd3MuY29tL25vZGVncm91cD1FRklDQVItUFJPRFVDVElPTi1HUk9VUCIKCi0tLy8tLQ=="
}

resource "aws_launch_template" "lt_0da9aa704cb39abcb" {
  tags = {
    "eks:cluster-name"   = "EFICAR-CLUSTER"
    "eks:nodegroup-name" = "EFICAR-NODE-GROUP"
  }

  tags_all = {
    "eks:cluster-name"   = aws_eks_cluster.eficar_cluster.id
    "eks:nodegroup-name" = aws_iam_role.eficar_node_group.name
  }

  block_device_mappings {
    device_name = "/dev/xvda"
    ebs {
      delete_on_termination = aws_vpc.eficar_eks_vpc.enable_dns_support
      volume_size           = 50
      volume_type           = "gp2"
    }

  }

  default_version = 1
  iam_instance_profile {
    name = "eks-70c8f4bc-971d-c3b2-7fe0-d44be7826f0b"
  }

  image_id      = "ami-0d8d45ac56718bf70"
  instance_type = "t3.large"
  key_name      = aws_key_pair.eficar_key.id
  metadata_options {
    http_put_response_hop_limit = 2
    instance_metadata_tags      = "disabled"
  }

  name = aws_iam_instance_profile.eks_70c8f4bc_971d_c3b2_7fe0_d44be7826f0b.id
  network_interfaces {
    security_groups = [aws_security_group.eks_cluster_sg_eficar_cluster_1745541113.id, aws_security_group.sg_03953694db39c4aaa.id]
  }

  user_data = "TUlNRS1WZXJzaW9uOiAxLjAKQ29udGVudC1UeXBlOiBtdWx0aXBhcnQvbWl4ZWQ7IGJvdW5kYXJ5PSIvLyIKCi0tLy8KQ29udGVudC1UeXBlOiB0ZXh0L3gtc2hlbGxzY3JpcHQ7IGNoYXJzZXQ9InVzLWFzY2lpIgojIS9iaW4vYmFzaApzZXQgLWV4CkI2NF9DTFVTVEVSX0NBPUxTMHRMUzFDUlVkSlRpQkRSVkpVU1VaSlEwRlVSUzB0TFMwdENrMUpTVVJDVkVORFFXVXlaMEYzU1VKQlowbEpUbXB0V25oTFExQjZiazEzUkZGWlNrdHZXa2xvZG1OT1FWRkZURUpSUVhkR1ZFVlVUVUpGUjBFeFZVVUtRWGhOUzJFelZtbGFXRXAxV2xoU2JHTjZRV1ZHZHpCNVRrUkJORTFxV1hsTmVsRjVUV3BzWVVaM01IcE9SRUUwVFdwUmVVMTZVVE5OYW14aFRVSlZlQXBGZWtGU1FtZE9Wa0pCVFZSRGJYUXhXVzFXZVdKdFZqQmFXRTEzWjJkRmFVMUJNRWREVTNGSFUwbGlNMFJSUlVKQlVWVkJRVFJKUWtSM1FYZG5aMFZMQ2tGdlNVSkJVVVJEYkhkUVluUXJTRmxyTVVOUVVTOTFOVU5SZFRBMlVHY3hUMkZyVmxkWFIyaHNkazQ1Wm5SUGFsa3daSGswVTFoVkt6RkpXRGRyZERFS2NYRkRZVk5LVUVjMlNDdG5lWGc0UlhwMWRGVk5aV293UkV4SFF6Qm9PVEZ2WjA5a2NVRjFiSFI2WkVzelNUUXhWbWxoV0RBemJtcHhPWGhKYmtOUU1ncHhjMGN5YW1SblNFSXlZbE5MTVZkNldFNUpRV2cxUmxOalRVSTFZbGxKT0hOQk5HNWxVU3N5U0VvMWFIRkVRM0IzWmpGRmRTOUZZV0paZWk5bGJrTk1Da1J4ZVRKa00yeHlZM0JQZVdsRWNsSXdTRWhyUmsxd1JsSnZkR3BtUzJjNVoyOWhXRTU1UVRrMk56WnVTblJQVjB4R0wyNDROVzVrYlVoV1MzQldlVTBLY1hSb0wyaGtOVWx4ZDFwUllUWkdVamM0WjFoNkswbEpXWGhIUTJRME5pOW9SbWgwVm1oUFl5dHNVMFo1Y0doalZVcFVVVzlHYkVKTmRUTlplbE5oTVFweFYweFVWVEE0UkhGclVrY3JRMkozTjNaRE1qaGlWMU5tUmpsUVFXZE5Ra0ZCUjJwWFZFSllUVUUwUjBFeFZXUkVkMFZDTDNkUlJVRjNTVU53UkVGUUNrSm5UbFpJVWsxQ1FXWTRSVUpVUVVSQlVVZ3ZUVUl3UjBFeFZXUkVaMUZYUWtKVE5FWkRaRmh3VVhGcFF6UXJSVWxDYjFOd2JtUXpSVkF5WVhwRVFWWUtRbWRPVmtoU1JVVkVha0ZOWjJkd2NtUlhTbXhqYlRWc1pFZFdlazFCTUVkRFUzRkhVMGxpTTBSUlJVSkRkMVZCUVRSSlFrRlJRMjl4Y0ZGaU5XVjNaZ3BZZEVoT1oyUk9OMDlKT1c1elIyRlJNMHRvVTB4cFREWnVZVlZOVG1GcGJFRTFhMkZEVG10WVV6VktURGx1ZDBOMlEzVjZVMkZrV0RsVVowSlBkVk50Q2tWUmNqTnVZbFZrVVZkNVUwUkhXRXhLYW10MGRrUTBkbTVSWTJjMk0yVlBXVkk0YldwbmJVaDJWVTVhVlhkSFJWYzFhbEp2U1dwbU5HaHVjMDkxZWxJS1pIcHVjM2hXYTFaM1prUTFPRUpzUVRKalFuZG5PVGxtU1M5a05sbDZOWFZRTWtOSFRFcHhkRWRCV1V0d1dsbHphVWN4WXpFMmJEQlJPV1JyYlVRMmVRcHpjVlpJTmtGRWJVaEVhVzFsUTJaT05IWnVjR2N3UVhvd1VUTjRZalZ4ZVZCRVRVRjFiMlZ5Wld3eFZIYzVPV3BQU0VaNVdIVTVjMUJLV2pNdlZsQnZDazVRY1dsUlEzQXZTamRDUkRkTFVGSjBlbWwwVDBKblNEWkVRVFpWTUdKR0wyNVVZM0ZKWTJOUUwyTnlOVXhZZVZjMWFubGFZMkZQTDJ4VWREVndXRFlLVTJwWVEwUndVRXhzZVVRMkNpMHRMUzB0UlU1RUlFTkZVbFJKUmtsRFFWUkZMUzB0TFMwSwpBUElfU0VSVkVSX1VSTD1odHRwczovL0YyMUZCNDYwODUzRjYyMThDN0Y4Mzc5N0E0RkI3QUJELmdyNy5hcC1ub3J0aGVhc3QtMi5la3MuYW1hem9uYXdzLmNvbQpLOFNfQ0xVU1RFUl9ETlNfSVA9MTAuMC4wLjEwCi9ldGMvZWtzL2Jvb3RzdHJhcC5zaCBFRklDQVItQ0xVU1RFUiAtLWt1YmVsZXQtZXh0cmEtYXJncyAnLS1ub2RlLWxhYmVscz1la3MuYW1hem9uYXdzLmNvbS9ub2RlZ3JvdXAtaW1hZ2U9YW1pLTBkOGQ0NWFjNTY3MThiZjcwLGVrcy5hbWF6b25hd3MuY29tL2NhcGFjaXR5VHlwZT1PTl9ERU1BTkQsZWtzLmFtYXpvbmF3cy5jb20vbm9kZWdyb3VwPUVGSUNBUi1OT0RFLUdST1VQIC0tbWF4LXBvZHM9MzUnIC0tYjY0LWNsdXN0ZXItY2EgJEI2NF9DTFVTVEVSX0NBIC0tYXBpc2VydmVyLWVuZHBvaW50ICRBUElfU0VSVkVSX1VSTCAtLWRucy1jbHVzdGVyLWlwICRLOFNfQ0xVU1RFUl9ETlNfSVAgLS11c2UtbWF4LXBvZHMgZmFsc2UKCi0tLy8tLQ=="
}
resource "aws_autoscaling_group" "eks_eficar_node_group_70c8f4bc_971d_c3b2_7fe0_d44be7826f0b" {
  availability_zones        = ["ap-northeast-2a", aws_db_instance.eficar_develop.availability_zone, aws_db_instance.eficar_prod.availability_zone]
  capacity_rebalance        = true
  default_cooldown          = 300
  desired_capacity          = 3
  enabled_metrics           = ["GroupStandbyInstances", "WarmPoolWarmedCapacity", "GroupAndWarmPoolTotalCapacity", "GroupTotalInstances", "GroupTotalCapacity", "GroupInServiceCapacity", "WarmPoolTerminatingCapacity", "GroupStandbyCapacity", "GroupPendingInstances", "WarmPoolMinSize", "GroupTerminatingInstances", "WarmPoolPendingCapacity", "GroupDesiredCapacity", "GroupAndWarmPoolDesiredCapacity", "GroupInServiceInstances", "GroupTerminatingCapacity", "GroupMinSize", "GroupMaxSize", "WarmPoolTotalCapacity", "GroupPendingCapacity", "WarmPoolDesiredCapacity"]
  health_check_grace_period = 15
  health_check_type         = "EC2"
  max_size                  = 6
  metrics_granularity       = "1Minute"
  min_size                  = 3
  mixed_instances_policy {
    instances_distribution {
      on_demand_allocation_strategy            = "prioritized"
      on_demand_percentage_above_base_capacity = 100
      spot_allocation_strategy                 = "lowest-price"
      spot_instance_pools                      = 2
    }

    launch_template {
      launch_template_specification {
        launch_template_id   = aws_launch_template.lt_0da9aa704cb39abcb.id
        launch_template_name = aws_iam_instance_profile.eks_70c8f4bc_971d_c3b2_7fe0_d44be7826f0b.id
        version              = "3"
      }

      override {
        instance_type = "t3.large"
      }

    }

  }

  name                    = "eks-EFICAR-NODE-GROUP-70c8f4bc-971d-c3b2-7fe0-d44be7826f0b"
  service_linked_role_arn = aws_iam_role.awsserviceroleforautoscaling.arn
  tag {
    key                 = "eks:nodegroup-name"
    propagate_at_launch = true
    value               = aws_iam_role.eficar_node_group.name
  }

  tag {
    key                 = "eks:cluster-name"
    propagate_at_launch = true
    value               = aws_eks_cluster.eficar_cluster.id
  }

  tag {
    key                 = "k8s.io/cluster-autoscaler/EFICAR-CLUSTER"
    propagate_at_launch = true
    value               = "owned"
  }

  tag {
    key                 = "kubernetes.io/cluster/EFICAR-CLUSTER"
    propagate_at_launch = true
    value               = "owned"
  }

  tag {
    key                 = "k8s.io/cluster-autoscaler/enabled"
    propagate_at_launch = true
    value               = aws_vpc.eficar_eks_vpc.enable_dns_support
  }

  termination_policies = ["AllocationStrategy", "OldestLaunchTemplate", "OldestInstance"]
}

resource "aws_autoscaling_group" "eks_eficar_production_group_9aca5d19_8275_db04_a39c_1d33bad5fd20" {
  availability_zones        = ["ap-northeast-2a", aws_db_instance.eficar_develop.availability_zone, aws_db_instance.eficar_prod.availability_zone]
  capacity_rebalance        = true
  default_cooldown          = 300
  desired_capacity          = 3
  enabled_metrics           = ["GroupStandbyInstances", "WarmPoolWarmedCapacity", "GroupAndWarmPoolTotalCapacity", "GroupTotalInstances", "GroupTotalCapacity", "GroupInServiceCapacity", "WarmPoolTerminatingCapacity", "GroupStandbyCapacity", "GroupPendingInstances", "WarmPoolMinSize", "GroupTerminatingInstances", "WarmPoolPendingCapacity", "GroupDesiredCapacity", "GroupAndWarmPoolDesiredCapacity", "GroupInServiceInstances", "GroupTerminatingCapacity", "GroupMinSize", "GroupMaxSize", "WarmPoolTotalCapacity", "GroupPendingCapacity", "WarmPoolDesiredCapacity"]
  health_check_grace_period = 15
  health_check_type         = "EC2"
  max_size                  = 10
  metrics_granularity       = "1Minute"
  min_size                  = 3
  mixed_instances_policy {
    instances_distribution {
      on_demand_allocation_strategy            = "prioritized"
      on_demand_percentage_above_base_capacity = 100
      spot_allocation_strategy                 = "lowest-price"
      spot_instance_pools                      = 2
    }

    launch_template {
      launch_template_specification {
        launch_template_id   = aws_launch_template.lt_081fedbedfdf28c3b.id
        launch_template_name = aws_iam_instance_profile.eks_9aca5d19_8275_db04_a39c_1d33bad5fd20.id
        version              = "1"
      }

      override {
        instance_type = "t3a.xlarge"
      }

    }

  }

  name                    = "eks-EFICAR-PRODUCTION-GROUP-9aca5d19-8275-db04-a39c-1d33bad5fd20"
  service_linked_role_arn = aws_iam_role.awsserviceroleforautoscaling.arn
  tag {
    key                 = "eks:cluster-name"
    propagate_at_launch = true
    value               = aws_eks_cluster.eficar_cluster.id
  }

  tag {
    key                 = "k8s.io/cluster-autoscaler/EFICAR-CLUSTER"
    propagate_at_launch = true
    value               = "owned"
  }

  tag {
    key                 = "eks:nodegroup-name"
    propagate_at_launch = true
    value               = "EFICAR-PRODUCTION-GROUP"
  }

  tag {
    key                 = "kubernetes.io/cluster/EFICAR-CLUSTER"
    propagate_at_launch = true
    value               = "owned"
  }

  tag {
    key                 = "k8s.io/cluster-autoscaler/enabled"
    propagate_at_launch = true
    value               = aws_vpc.eficar_eks_vpc.enable_dns_support
  }

  termination_policies = ["AllocationStrategy", "OldestLaunchTemplate", "OldestInstance"]
}

resource "aws_eks_cluster" "eficar_cluster" {
  kubernetes_network_config {
    ip_family         = "ipv4"
    service_ipv4_cidr = "10.0.0.0/16"
  }

  name     = "EFICAR-CLUSTER"
  role_arn = aws_iam_role.eficar_eks_cluster_role.arn
  version  = "1.32"
  vpc_config {
    endpoint_private_access = true
    endpoint_public_access  = true
    public_access_cidrs     = ["0.0.0.0/0"]
    security_group_ids      = [aws_security_group.sg_0b0f1af65da1aa63e.id]
    subnet_ids              = [aws_subnet.eficar_pub_bastion.id, aws_subnet.eficar_pub_nat.id]
  }

}
