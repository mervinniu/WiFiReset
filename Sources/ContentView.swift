import SwiftUI

struct ContentView: View {
    @StateObject private var monitor = HotspotMonitor.shared

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("监控开关")) {
                    Toggle("后台监控车机蓝牙", isOn: Binding(
                        get: { monitor.isMonitoring },
                        set: { on in
                            if on { monitor.start() } else { monitor.stop() }
                        }))
                    Text("状态：\(monitor.lastAction)")
                    HStack {
                        Text("车机判定：")
                        Text(monitor.detectedConnected ? "已连接" : "未连接")
                            .foregroundColor(monitor.detectedConnected ? .green : .secondary)
                    }
                    .font(.footnote)
                    if monitor.mode == .ble {
                        Text("BLE：\(monitor.bleInfo)")
                            .font(.footnote).foregroundColor(.secondary)
                    } else {
                        Text("当前音频输出：\(monitor.currentRouteName)")
                            .font(.footnote).foregroundColor(.secondary)
                    }
                }

                Section(header: Text("检测模式")) {
                    Picker("模式", selection: $monitor.mode) {
                        ForEach(HotspotMonitor.MonitorMode.allCases) { m in
                            Text(m.rawValue).tag(m)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: monitor.mode) { _ in
                        if monitor.isMonitoring { monitor.stop(); monitor.start() }
                    }
                    Text("常驻(音频保活)：监测车机蓝牙 HFP/A2DP 连接，连接时重置 Wi-Fi；断开始终不操作。")
                        .font(.caption).foregroundColor(.secondary)
                    Text("省电(BLE唤醒)：先绑定车机 BLE，之后车机出现/消失由系统唤醒，几乎不耗电。")
                        .font(.caption).foregroundColor(.secondary)
                }

                Section(header: Text("车机蓝牙名称")) {
                    TextField("例如：Mazda（音频模式匹配用）", text: $monitor.targetDeviceName)
                    Text("音频模式下只匹配名称包含该字符串的蓝牙设备；留空则任意蓝牙音频设备都会触发。建议填写车机蓝牙名称的一部分。")
                        .font(.caption).foregroundColor(.secondary)
                }

                if monitor.mode == .ble {
                    Section(header: Text("绑定车机 BLE")) {
                        if monitor.boundUUID == nil {
                            Button(monitor.isScanning ? "停止扫描" : "扫描周边 BLE") {
                                if monitor.isScanning { monitor.stopScan() } else { monitor.startScan() }
                            }
                            ForEach(monitor.discovered) { dev in
                                Button { monitor.selectDevice(dev) } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(dev.name).font(.body)
                                            Text(dev.uuidString)
                                                .font(.caption2).foregroundColor(.secondary)
                                        }
                                        Spacer()
                                        Text("\(dev.rssi) dBm")
                                            .font(.caption2).foregroundColor(.secondary)
                                    }
                                }
                            }
                            Text("上车后在前台点「扫描周边 BLE」，找到你的车机点一下即绑定。")
                                .font(.caption).foregroundColor(.secondary)
                        } else {
                            HStack {
                                Text(monitor.boundName.isEmpty ? (monitor.boundUUID ?? "") : monitor.boundName)
                                    .font(.footnote)
                                    .lineLimit(1)
                                Spacer()
                                Button("重新选择") { monitor.unbind() }
                            }
                        }
                    }
                }

                Section(header: Text("Wi-Fi 重置快捷指令")) {
                    TextField("快捷指令名称", text: $monitor.wifiResetShortcutName)
                    Text("在「快捷指令」App 自建一条，名称与上面一致，动作依次为：\n1. 设定 Wi-Fi：关闭\n2. 等待：3 秒\n3. 设定 Wi-Fi：打开")
                        .font(.caption).foregroundColor(.secondary)
                    Button("测试执行") { monitor.testRun() }
                }

                Section(header: Text("说明")) {
                    Text("只在车机蓝牙「从未连接变为已连接」时执行一次；断开蓝牙不做任何操作。\n锁屏时 openURL 可能被系统延后到解锁后执行，属 iOS 限制。")
                        .font(.caption).foregroundColor(.secondary)
                }
            }
            .navigationTitle("车机 Wi-Fi 重置")
        }
    }
}
