checks {
  disabled = ["promql/impossible", "rule/dependency", "promql/fragile", "promql/nan"]
}

// The kubelet's certificate alerts name the node from each series' resource in their descriptions. Their info()
// matches any node, so that a series without one is kept rather than dropped, which this check takes for a regexp
// that could be dropped.
rule {
  match {
    kind = "alerting"
    name = "Kubelet(Client|Server)Certificate(Expiration|RenewalErrors)"
  }
  disable = ["promql/regexp"]
}
