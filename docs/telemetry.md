# Telemetry sources and limitations

| Metric | macOS source | Interpretation |
| --- | --- | --- |
| CPU | Mach host_processor_info | Utilization from tick deltas. A dashboard reading of 100% means all cores are busy. |
| Memory | Mach host_statistics64, kernel page size and sysctl | Used, application, and cached memory are estimates. Cached categories can overlap other categories. |
| GPU | IOAccelerator PerformanceStatistics | Driver counters vary by hardware and macOS. Renderer and tiler percentages can overlap. |
| Temperature | AppleSMC sensors | Available CPU and GPU sensor readings are averaged and filtered to a plausible range. Readings do not represent the hottest point on the chip. |
| Energy | AppleSMC PSTR, AppleSmartBattery and ProcessInfo.thermalState | PSTR reports controller power. Thermal state is categorical. |
| Network | NET_RT_IFLIST2 interface byte counters | Rates are calculated on active en interfaces. This includes local traffic. Interface changes and resets require a new baseline. |
| Storage | FileManager volume capacity, IOBlockStorageDriver statistics | Capacity reflects the shared APFS pool. I/O rates can include external drives. |
| Processes | libproc and Mach timebase | Process CPU is a rate and 100% corresponds to one core. RSS differs from memory footprint. Access to some statistics may be restricted. |

Unavailable readings are shown as missing. Sampling intervals are 1, 2, or 5 seconds. Energy and temperature are sampled at most every two seconds. CPU utilization and I/O rates require a baseline before the first rate can appear.
