// Copyright kubernetes-mixin Authors
// SPDX-License-Identifier: Apache-2.0
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

{
  _config+:: {
    nodeExporterSelector: 'job="node-exporter"',
  },

  prometheusRules+:: {
    groups+: [
      {
        name: 'node.rules',
        rules: [
          {
            // This rule gives the number of CPUs per node.
            record: 'node:node_num_cpu:sum',
            expr: |||
              count by (%(clusterLabel)s, %(nodeLabel)s) (
                # Distinct CPUs: a replaced node-exporter pod's series stay for the lookback beside its successor's.
                count by (%(clusterLabel)s, %(nodeLabel)s, cpu) (
                  # The node from each series' resource, dropping a series without one.
                  info(node_cpu_seconds_total{mode="idle",%(nodeExporterSelector)s}, {%(nodeLabel)s=~".+"})
                )
              )
            ||| % $._config,
          },
          // Add separate rules for Available memory, so we can aggregate across clusters in dashboards.
          {
            record: ':node_memory_MemAvailable_bytes:sum',
            expr: |||
              sum(
                node_memory_MemAvailable_bytes{%(nodeExporterSelector)s} or
                (
                  node_memory_Buffers_bytes{%(nodeExporterSelector)s} +
                  node_memory_Cached_bytes{%(nodeExporterSelector)s} +
                  node_memory_MemFree_bytes{%(nodeExporterSelector)s} +
                  node_memory_Slab_bytes{%(nodeExporterSelector)s}
                )
              ) by (%(clusterLabel)s)
            ||| % $._config,
          },
          {
            // This rule gives cpu utilization per node.
            record: 'node:node_cpu_utilization:ratio_rate5m',
            expr: |||
              avg by (%(clusterLabel)s, %(nodeLabel)s) (
                sum without (mode) (
                  # The node from each series' resource, dropping a series without one.
                  info(rate(node_cpu_seconds_total{mode!="idle",mode!="iowait",mode!="steal",%(nodeExporterSelector)s}[5m]), {%(nodeLabel)s=~".+"})
                )
              )
            ||| % $._config,
          },
          {
            // This rule gives cpu utilization per cluster
            record: 'cluster:node_cpu:ratio_rate5m',
            expr: |||
              avg by (%(clusterLabel)s) (
                node:node_cpu_utilization:ratio_rate5m
              )
            ||| % $._config,
          },
        ],
      },
    ],
  },
}
