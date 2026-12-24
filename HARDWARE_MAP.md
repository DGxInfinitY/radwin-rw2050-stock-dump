# RADWIN IPQ4029 (`RW-2050-6HC5`) Hardware & Firmware Audit

Systematic Phase 2 offline reverse-engineering map of the unpacked RADWIN 5 GHz SU/Alpha dump (`/home/donovan/radwin_fs/`) to support a mainline OpenWrt + Reticulum port.

## Board & Unit Identity Summary

| Field | Value | Source |
| :--- | :--- | :--- |
| **Product P/N** | `RW-2050-6HC5` (`RW2000/ODU/Alpha/F58/FCC/INT/500M`) | `rootfs_data/etc/config/vendor`, `rootfs_data/flashVolume/flashDisk/HighLink/Config/Odu/device.ini` |
| **Product ID** | `5KDE/F58/PTP/500/FCC/INT/22/GPS` (5.8 GHz FCC, integrated 22 dBi antenna, integrated GPS) | `rootfs_data/flashVolume/flashDisk/HighLink/Config/Odu/device.ini` |
| **Serial / HW Rev** | `P21160IC00Y00121`, `HW_Rev=710H`, `HW_SW=710H5143`, `Ant_PN=MR0204670` | `boot/mtd8_ART.bin` (`0x32000`), `rootfs_data/etc/config/vendor` |
| **HW Capabilities (`HW_Cap`)** | `394495` (`0x000604FF`): `GPS=Supported` (bit 10), `Dying Gasp=Supported` (bit 17), `FPGA_ID=0` (`Generic` / no FPGA, bits 15–16), `BSA_ANTENNA=0` (bit 11), `SYNC_E=0` (bit 12), `1588v2_TC=0` (bit 13), `Gyro=NOT Supported` (bit 18 = 1), `CBW_5_&_10_Mhz=Supported` (bit 19 = 0) | `rootfs_data/etc/config/vendor`, decoded from `_Z19PrintHWCapabilitiesv` (`0x001e1cf0`) in `app1/oduCompIPQLinux` and `app1/scripts/load-ko` |
| **SoC / DTS Base** | Qualcomm IPQ40xx (4× ARM Cortex-A7, 512 MB RAM `0x80000000` len `0x20000000`), DTS `model = "Qualcomm Technologies, Inc. IPQ40xx/AP-DK04.1-C1"`, `compatible = "qcom,ipq40xx-apdk04.1", "qcom,ipq40xx"` (note: U-Boot `machid=8010001` is AP-DK01.1-C1, while the live DTB is AP-DK04.1-C1-derived) | `radwin.dts` (`/`, `/memory`), `boot/uboot_env.txt` |
| **Bootloader / Stock Kernel** | `ULCBoot_b0007_Dec 06 2016_08:33:35` (`mtd7`), Linux `3.14.43` (OpenWrt FIT image with Xenomai/RTDM) | `boot/mtd7_APPSBL.bin`, `kernel1/kernel1.bin`, `rdw_common/oduLinux.log.old` |
| **MAC Addresses** | Ethernet (`br-lan` / `eth0`): `00:15:67:91:c7:0b`; `wifi0` (2.4 GHz): `00:15:67:80:14:71`; `wifi1` (`rdw_modem`, 5 GHz): `00:15:67:91:c7:0c` | `boot/mtd8_ART.bin`, `rootfs_data/etc/config/vendor` |

---

## 1. Native Wi-Fi & Calibration

### DTS Nodes & Chain Assignment
Both native IPQ4029 WCSS radios are **enabled** (`status = "ok"`) in `radwin.dts`, and **both are physically populated and calibrated in `0:ART`**, but they are driven by **two completely different drivers** in stock firmware:

| Radio | DTS Node (`radwin.dts`) | `core-id` | `compatible` | Stock Driver & Role | Chain Mask & MAC (from `0:ART`) |
| :--- | :--- | :---: | :--- | :--- | :--- |
| **`wifi0` (2.4 GHz)** | `/soc/wifi@a000000` | `0x00` | `"qca,wifi-ipq40xx"` | Proprietary QCA 10.4 `umac.ko` (via `qcawifi.sh`). Runs management AP `ath0` (ch 6 / 2437 MHz, `11ng`, 15 dBm, SSID `R-P21160IC00Y00121`) bridged into `br-wan` (`192.168.1.1/24`). | **1×1** (`mask=0x11`, `num_rf_chain=1` confirmed in `rdw_common/oduLinux.log`), MAC `00:15:67:80:14:71`, `boardId=20 (0x14)`, `sub_vendor=d211` |
| **`wifi1` (5 GHz)** | `/soc/wifi@a800000` | `0x01` | `"qca,rdwm-ipq40xx"`, `"qca,wifi-ipq40xx"` | RADWIN out-of-tree Xenomai/RTDM driver `app1/odu-ko/rt_ath10k.ko` (*"Radwin backhaul modem driver; version: 0.2.6"*). Matches `"qca,rdwm-ipq40xx"` first at `t=25.9s` (`START=80` `oduComp` -> `load-ko`), before `umac.ko` loads at `t=50.9s`. **This is the 5 GHz directional backhaul radio.** | **2×2 MIMO** (`mask=0x33`), MAC `00:15:67:91:c7:0c`, `boardId=21 (0x15)`, `sub_vendor=d531` |

### Calibration Extraction (`0:ART` / `mtd8`) & Board-Data Loading
1. **Preinit Extraction (`rootfs/lib/preinit/81_load_wifi_board_bin` -> `rootfs/lib/read_caldata_to_fs.sh`):**
   - `ipq806x_board_detect()` (`rootfs/lib/ipq806x.sh`) reads `/proc/device-tree/model` (`AP-DK04.1-C1`) -> sets board name `ap-dk04.1-c1`, matching `ap-dk0*`.
   - `do_load_ipq4019_board_bin()` extracts both 12,064-byte (`377 * 32`) pre-cal/boarddata blobs from `0:ART` (`/dev/mtdblock8`, verified directly against `boot/mtd8_ART.bin`):
     - **`/tmp/wifi0.caldata`**: `dd if=/dev/mtdblock8 of=/tmp/wifi0.caldata bs=32 count=377 skip=128` -> **offset `0x1000`**, length `12064` (`0x2f20`), checksum `0x1648` (verified in `rdw_common/oduLinux.log.old`: `qc98xx_verify_checksum: flash checksum passed: 0x1648`).
     - **`/tmp/wifi1.caldata`**: `dd if=/dev/mtdblock8 of=/tmp/wifi1.caldata bs=32 count=377 skip=640` -> **offset `0x5000`**, length `12064` (`0x2f20`), checksum `0x0bc1`.
2. **Firmware & Board-Data Paths:**
   - **`wifi0` (2.4 GHz):**
     - `rootfs/etc/init.d/boot` (`radwin_manual_wifi`) creates `/tmp/33-qca-wifi-10.4-unified-profile` (symlinked at `rootfs_data/etc/modules.d/33-qca-wifi-10.4-unified-profile`) loading `asf`, `adf`, `ath_hal`, `ath_rate_atheros`, `ath_dfs`, `ath_spectral`, `hst_tx99`, `ath_dev`, `umac`, `ath_pktlog`, `smart_antenna` via `app1/scripts/qcawifi.sh` (which forces `low_mem_system="true"`).
     - Live boot log (`rdw_common/oduLinux.log.old` lines 74–118) shows `umac.ko` downloads `/tmp/wifi0.caldata` (12064 bytes) to `0xc0000`, executes `IPQ4019/hw.1/otp.bin` (reads `Board Id 20, CHIP Id 0`), then loads `IPQ4019/hw.1/boardData_1_0_IPQ4019_DK04_2G.bin`, `athwlan.codeswap.bin`, and `athwlan.bin` from `rootfs/lib/firmware/IPQ4019/hw.1/`.
     - UCI config: `rootfs_data/etc/config/wireless` defines only `wifi0` (`type qcawifi`, `hwmode 11ng`, `channel 6`, `txpower 15`).
   - **`wifi1` (5 GHz backhaul):**
     - `app1/scripts/DeployTarget.sh` populates `rootfs_data/lib/firmware/ath10k/QCA99X0/hw2.0/` with symlinks:
       - `board.bin -> /tmp/wifi1.caldata`
       - `firmware.bin -> /app/firmware/firmware.bin` (264,719 B, custom RADWIN WCSS firmware, `qca-fw-git-hash`: `fa31c7bfe0e11951960e62201dee9179cc39eb2b`)
       - `codeswap.bin -> /app/firmware/codeswap.bin` (100,450 B)
       - `otp.bin -> /app/firmware/otp.bin` (4,624 B)
     - `app1/scripts/oduComp` (lines 66–68) checks `/tmp/wifi1.caldata` for magic `0x2f20` (`hexdump -x -n 2 | grep 2f20`); if uncalibrated, it falls back to `app1/DefCalib/backhaul_default.bin`. On this unit, `0:ART` offset `0x5000` already has valid factory calibration (`0x2f20`, checksum `0x0bc1`).
     - `app1/scripts/wlan_vendor_prep` parses MAC, `sub_vendor` (offset `0x2c`), and `compensation` (offset `0x2e`) from both `/tmp/wifi0.caldata` and `/tmp/wifi1.caldata` into UCI `vendor.wifi` and `vendor.rdw_modem`.
   - **No `board-2.bin` exists in stock firmware:** The 3.14 QCA SDK uses standalone 12,064-byte `boardData_*.bin` / raw `pre-cal` files. For mainline OpenWrt (`ath10k`), both `wifi0` (`pre-cal-ahb-a000000.wifi.bin` from `0:ART` `0x1000`, 12,064 B) and `wifi1` (`pre-cal-ahb-a800000.wifi.bin` from `0:ART` `0x5000`, 12,064 B) can be extracted directly via `11-ath10k-caldata` and paired with mainline `ath10k` `QCA4019/hw1.0` `firmware-5.bin` + `board-2.bin` (or `board.bin`).

### Mainline OpenWrt Implication for 5 GHz
Because `wifi@a800000` (`wifi1`) is a **standard IPQ4029 native 5 GHz 2×2 MIMO WCSS radio** with real factory calibration data at `0:ART` `0x5000`, mainline OpenWrt's standard `ath10k` driver should be able to drive the **integrated 22 dBi 5 GHz directional antenna** directly using standard 802.11a/n/ac (subject to antenna switch/filter GPIO verification below).

---

## 2. AD9361 SDR & FPGA Subsystem

### Major Finding: **Not Active on This Unit (`RW-2050-6HC5`)**
Despite the presence of `/soc/rdw-fpga`, `/soc/rdw-spi/ad9361-phy@0`, and `/soc/qcom,msm_qpic@7980000` in `radwin.dts` (RADWIN ships one unified DTS and software image across multiple ODU SKUs), **this unit does NOT load any FPGA bitstream or AD9361 driver**, and its 5 GHz directional antenna is driven by **`wifi@a800000` (`wifi1`)**, not the AD9361+FPGA.

### Exact Evidence from Init Scripts, Kernel Modules, and Boot Logs
1. **Hardware Gating in `app1/scripts/load-ko`:**
   - `get_fpga_revision()` computes `FPGA_ID = (HW_Cap & 0x18000) >> 15` from `vendor.hw_rev.HW_Cap`:
     - **`FPGA_ID == 0` (`Generic`):** Standard 5 GHz SU/Alpha (this unit: `HW_Cap = 394495 = 0x604FF` -> `FPGA_ID = 0`). **Skips all FPGA and AD9361 loading.**
     - **`FPGA_ID == 1` (`TVWS` — TV White Spaces sub-GHz variant):** Runs `config_tvws_hw()` -> loads `app1/odu-ko/rdw_qpic_lcd.ko`, programs Altera FPGA via `app1/firmware/fpga/load-fpga` with `app1/firmware/fpga/ODU_altera.rbf` (174 KB), then `insmod`s `rdw-fpga.ko`, `rdw-spi.ko`, `ad9361_drv.ko`, and restarts `/etc/init.d/iiod` (`rootfs/etc/init.d/iiod`, `START=90`, runs `/usr/sbin/iiod`). AD9361 LTE filter profiles live in `app1/tvws/LTE{5,10,20,40}_MHz.txt`.
     - **`FPGA_ID == 2` (`LATTICE`):** Runs `config_lattice_fpga_hw()` -> loads `rdw_qpic_lcd.ko`, programs Lattice FPGA via `load-fpga` with `app1/firmware/fpga/ODU_lattice.rbf` (102 KB), and `insmod`s `rdw-fpga.ko` (no `rdw-spi.ko` or `ad9361_drv.ko`).
2. **Confirmed in Live Boot Log (`rdw_common/oduLinux.log.old`):**
   - `Mon Feb 13 15:50:36 2023` -> `rt_ath10k.ko` probes `a800000.wifi` (`ath10k_ahb a800000.wifi`, `RF chip ID is 0x3900ff`, `Target version is 0x1000000`) and loads the 4 firmware/board files.
   - `Mon Feb 13 15:50:41 2023 user.emerg syslog: Not TVWS device, not adding modules` — `config_tvws_hw()` exits immediately without loading `rdw_qpic_lcd.ko`, `rdw-fpga.ko`, `rdw-spi.ko`, or `ad9361_drv.ko`.
3. **Architecture of the Unused TVWS/FPGA Stack (for reference):**
   - **Host-to-FPGA bus:** `app1/odu-ko/rdw_qpic_lcd.ko` binds `/soc/qcom,msm_qpic@7980000` (`compatible = "qcom,mdss_qpic"`, `reg = <0x7980000 0x24000>`, `lcdc_irq`) and exports `mdss_qpic_init`, `qpic_send_pkt`, `qpic_read_data`.
   - **FPGA driver:** `app1/odu-ko/rdw-fpga.ko` binds `/soc/rdw-fpga` (`compatible = "rdw,rdw-fpga"`), talks to the FPGA over QPIC LCD, and exports `rdw_fpga_spi_r`, `rdw_fpga_spi_w`, `rdw_f_gpio_set`, `rdw_fpga_get_cookie`.
   - **SPI-over-FPGA bridge:** `app1/odu-ko/rdw-spi.ko` binds `/soc/rdw-spi` (`compatible = "rdw,rdw-spi"`), registers a Linux SPI master tunneled through `rdw_fpga_spi_r`/`w`.
   - **AD9361 driver:** `app1/odu-ko/ad9361_drv.ko` binds `/soc/rdw-spi/ad9361-phy@0` (`compatible = "adi,ad9361"`, `clocks = <&clock@0>` = 48 MHz `0x2dc6c00` `ad9361_ext_refclk`, 2R2T LVDS FDD).
   - **CPLD bitstream:** `app1/firmware/cpld/antenna_cpld.rpd` (140 KB) is referenced in `oduCompIPQLinux` exclusively by `CBSAGen3ControlAPI::CPLDFWUpdate` (Beamforming Smart Antenna / Jet units). `HW_Cap` bit 11 (`BSA_ANTENNA`) is `0` on this unit, so BSA/CPLD is not present.

### Other Out-of-Tree Kernel Modules (`app1/odu-ko/`)
Loaded on this unit by `app1/scripts/load-ko` (`config_common_hw`):
- `rdw_membuf.ko` — shared memory buffer char dev (`major 237, minor 0`, 75 MB mmap).
- `ethr_drv.ko` (`ethr_mtu=2048`) — Xenomai/RTDM real-time Ethernet hook into EDMA RX buffer pool + `tap0` (`tunctl`) bridged into `br-lan`.
- `rt_timer.ko` — Xenomai RTDM timers (`I1I2_TimerCore`, `GPS1PPS_TimerCore`).
- `rt_ath10k.ko` (`uart_print=1`) — RADWIN Xenomai/RTDM driver for `/soc/wifi@a800000`.
- `nrt_gyro.ko` (`/dev/gyro_dev`, `c 233 0`) — non-RT gyro driver (paired with `/soc/spi@78b5000/st-gyro-spi@0`, `compatible = "st,l3gd20"`, `spi_0_pinmux` GPIOs 12–15). Note: `HW_Cap` bit 18 marks `Gyro: NOT Supported` on this `710H` unit.
- `rt_inter_mit.ko` (`VersionNumber=2 TimerCore=2`, depends on `rt_ath10k`) — interference mitigation + LED GPIO driver (`gpio_id_map = [24, 33, 28, 29, 27, 32, 25, 30, 31]`).
- `ptp_ts_collector.ko` (`StatisticsMode=1 TimerCore=3 PtpWindowWidth=1`) — IEEE 1588 PTP timestamp collector over EDMA.

### 5 GHz RF Front-End Controls (`wifi1`)
Even without an FPGA, `app1/scripts/load-ko`, `app1/scripts/prod/`, and `app1/oduCompIPQLinux` (`CGpioMgrDk::Init` at `0x0076c8c8`) reveal external RF front-end control lines on this board:
- **Integrated Antenna Switching:** `GPIO 52` (output `0`) and `GPIO 54` (output `1`) are explicitly configured in `app1/scripts/load-ko` (`# Integrated antenna switching`).
- **Digital Step Attenuator (DCA):** `GPIO 61` and `GPIO 68` (commented out in `load-ko` as *"done in application and not for TVWS"*; initialized in `CGpioMgrDk::Init` at `0x76cb40`/`0x76cb5c`).
- **Bit-Banged External PLL SPI:** `GPIO 44` (`CLK`), `GPIO 45` (`ENX`), `GPIO 46` (`DATA`), and `GPIO 47` (`PLL_LOCK_DETECT` input) — configured in `load-ko` and used in `app1/scripts/prod/{write_pll.sh,init_pll.sh,set_freq.sh,check_detect.sh}` (likely for frequency-translating/downconverter or band-shifted variants such as 3.x/4.9/6 GHz, or production test; see Open Questions).
- **RF Filter Bank / FCC Filter:** `device.ini` sets `RfFilterBankMode=1;` and `oduCompIPQLinux` has `CQCA9890::SetFccFilterGpio` + `QCA9890PLL::clr_gpio_49` (`GPIO 49` is in `CGpioMgrDk` output table).

---

## 3. GPS / GNSS Subsystem

### Hardware & Chipset Identification
This unit **has integrated GPS enabled** (`HW_Cap & 0x400 != 0` in `rootfs_data/etc/config/vendor`; `GpsAntennaType=3` (*Integrated*) and `ProductId=.../GPS` in `rootfs_data/flashVolume/flashDisk/HighLink/Config/Odu/device.ini`).

| Parameter | Confirmed Value | Source |
| :--- | :--- | :--- |
| **GNSS Vendor / Driver Class** | **Telit Altair** (`GpsTelitAltairDevice`, vendor enum `1`) | `rdw_common/GPS/gps_vendor.txt` (`1` / `V50-1.0.0-N115-0104`), decoded from `GpsDeviceFactory::Create` (`0x003d24f8`: `0`=`GpsTelitQcaDevice`, `1`=`GpsTelitAltairDevice`, `2`=`GpsTcpDevice`) in `app1/oduCompIPQLinux` |
| **Detected Module FW String** | `V50-1.0.0-N115-0104` (responded to Telit private NMEA query `$PTWSVER,GET,TELIT`) | `rdw_common/GPS/gps_vendor.txt`, `app1/oduCompIPQLinux` (`PTWSVER`, `PTWSMODE`, `PTWSLNA`, `PTWSEPE`, `PTWSRESET`) |
| **UART Peripheral (DTS)** | `/soc/serial@78b0000` (`status = "ok"`, `compatible = "qcom,msm-uartdm-v1.4", "qcom,msm-uartdm"`, IRQ `0x6c`, `pinctrl-0 = <&serial1_pinmux>` = **`gpio8`, `gpio9`**, `function = "blsp_uart1"`). Note: `/soc/uart@78b0000` (`msm-hsuart-v14`, 4-wire `gpio8..11`) is `status = "disabled"`. | `radwin.dts` |
| **Linux Device Node** | `/dev/ttyMSM1` | `CBoardObjectOduDK::GetGpsDeviceName()` (`0x001d8488`) in `app1/oduCompIPQLinux` |
| **Baud Rate & Protocol** | **115200 bps, 8N1, standard NMEA** (with Telit `$PTWS*` proprietary commands). `GpsTelitAltairDevice::GetNmeaBaudRate()` (`0x003d72e8`) returns `115200` (`0x1c200`), and its `GetSupportedBaudRates()` table (`0x007ff7c0`) contains only `[115200]`. *(By contrast, vendor `0` `GpsTelitQcaDevice` uses 9600 bps and `$PSRF*` SiRF commands.)* | `app1/oduCompIPQLinux` (`0x003d72e8`, `0x007ff7c0`) |
| **GPS Power / Reset GPIO** | **IPQ4029 `GPIO 23`** (active-high enable / low-then-high reset pulse). Confirmed in `app1/scripts/load-ko` (`devmem 0x1017000 32 0x200; devmem 0x1017004 32 0x0; devmem 0x1017004 32 0x2`) and `InitGpsOn()` (`0x001d1354`: `DEBUG_CLEAR_GPIO(23)` / `DEBUG_SET_GPIO(23)`). | `app1/scripts/load-ko`, `app1/oduCompIPQLinux` |
| **GPS 1PPS Input GPIO** | **IPQ4029 `GPIO 10`** (direct TLMM input read `*(tlmm_base + 0xa000 + 4) & 1`, configured as input in `CGpioMgrDk::Init` table `0x008a0394`). Because `serial@78b0000` uses only 2-wire `serial1_pinmux` (`gpio8`, `gpio9`), `gpio10` is free for 1PPS! | `DKPPSSignal::Is1PPSActive()` (`0x001d84a4`) & `CGpioMgrDk::Init()` (`0x0076c8c8`) in `app1/oduCompIPQLinux` |

### OpenWrt / Reticulum Integration Notes
- In mainline OpenWrt DTS: enable `blsp1_uart2` (`serial@78b0000`) on `gpio8`/`gpio9` (`blsp_uart1`), export/assert **`GPIO 23` HIGH** (e.g., via `gpio-hog` or init script) to power/release the Telit Altair GNSS module, and bind **`pps-gpio`** to **`GPIO 10`** (`pps { compatible = "pps-gpio"; gpios = <&tlmm 10 GPIO_ACTIVE_HIGH>; };`) for `gpsd` + `chrony` Stratum-1 NTP!
- **Watch out for `gpio8`/`gpio9`:** `app1/scripts/load-ko` only remuxes `gpio8`/`gpio9` to `0x20C` (Wi-Fi UART) on *non-GPS* units; on GPS units like this one, they stay on `blsp_uart1`.

---

## 4. OpenWrt Porting Essentials

### 4.1 Ethernet PHY / Switch Wiring
| Component | DTS Node (`radwin.dts`) | Verified Configuration |
| :--- | :--- | :--- |
| **ESS Interface** | `/soc/ess_tcsr@1953000` | `qcom,ess-interface-select = <0x00>` (**PSGMII** internal QCA8075 5-port PHY) |
| **PSGMII Block** | `/soc/ess-psgmii@98000` | `compatible = "qcom,ess-psgmii"`, `psgmii_access_mode = "local bus"`, `resets = <&gcc 0x4d>` (`psgmii_rst`) |
| **MDIO Bus** | `/soc/mdio@90000` | `compatible = "qcom,ipq40xx-mdio"`, `reg = <0x90000 0x64>`, 5 internal PHYs `ethernet-phy@0`..`ethernet-phy@4`. **Live-verified:** `/sys/bus/mdio_bus/devices/90000.mdio:00..04/phy_id` all return **`0x004dd0b2`** (Qualcomm Atheros **QCA8075** internal Malibu 5-port Gigabit PSGMII PHY). MDIO pins live-verified on **`GPIO 6` & `GPIO 7`** (`0x4806`). |
| **ESS Switch** | `/soc/ess-switch@c000000` | `switch_cpu_bmp = <0x01>` (port 0 = CPU), `switch_lan_bmp = <0x1e>` (ports 1–4), `switch_wan_bmp = <0x20>` (port 5), `switch_mac_mode = <0x00>`, `switch_initvlas = <0x7c 0x54>`, 5 `led_source@0..4` nodes. |
| **EDMA / GMAC** | `/soc/edma@c080000` | `qcom,port_id_wan = <0x05>`, `qcom,phy_mdio_addr = <0x04>`, `qcom,poll_required = <0x01>`, `qcom,mdio_supported`, `qcom,forced_speed = <1000>`, `qcom,forced_duplex = <1>`, `gmac0` (`eth0`) and `gmac1` (`eth1`). |
| **Active Physical Port** | **Switch Port 5 (`PHY4`, `mdio@90000/ethernet-phy@4`) -> `gmac0` (`eth0`)** | Confirmed by `boot/uboot_env.txt` (`ethact=eth0`), `rootfs_data/etc/config/network` (`switch_vlan` VLAN 1 `ports '0t 5'`, `lan` bridges `eth0` + `rdwair0` with MAC `00:15:67:91:c7:0b`), `app1/scripts/network_config`, and `app1/scripts/network` (sets both `default_lan_tag` and `default_wan_tag` to `1`). `eth1` (`gmac1`, ports 1–4) is unpopulated externally and only bridged with `ath0` in `br-wan` for the 2.4 GHz management AP. |

> **OpenWrt DTS Porting Note:** Mainline OpenWrt IPQ40xx uses DSA (`qca8k` / `ipq4019-ess-switch` + `ipqess` on modern kernels, or `ar40xx` on older kernels). Only **Port 5 (`phy4` at MDIO address `4`)** is wired to the external PoE RJ45 jack (same as single-port IPQ40xx outdoor CPEs / `eth0` = WAN port on AP-DK04.1-C1). MAC address `00:15:67:91:c7:0b` is stored as ASCII key/value text in `0:ART` at offset `0x32000` (`Eth_Mac=...`), not as raw binary bytes.

### 4.2 Serial Console & Peripheral Buses
- **Serial Console:** `/soc/serial@78af000` (`blsp1_uart1`, `serial0_pinmux` = **`gpio16`, `gpio17`**, `function = "blsp_uart0"`), **115200 8N1** (`abaudrate=115200` in `boot/uboot_env.txt`).
- **GPS UART:** `/soc/serial@78b0000` (`blsp1_uart2`, `serial1_pinmux` = **`gpio8`, `gpio9`**, `function = "blsp_uart1"`), **115200 8N1**.
- **SPI0:** `/soc/spi@78b5000` (`spi_0_pinmux` = **`gpio12..15`**, `blsp_spi0`), child `st-gyro-spi@0` (`compatible = "st,l3gd20"`, 8 MHz max). **Live-verified:** built-in driver `/sys/bus/spi/drivers/st-gyro-spi` failed to bind `spi0.0` (no L3GD20 populated, matching `HW_Cap` bit 18).
- **I2C0 / I2C1:** `/soc/i2c@78b7000` (`gpio20`, `gpio21`, children `qca_codec@12` & `lcd_ts@40` both `disabled`), `/soc/i2c@78b8000` (`gpio34`, `gpio35`, no children). **Live-verified:** `i2c-0` has pull-ups (clean NACKs, no devices on `0x30–0x37` / `0x50–0x5f`); `i2c-1` is floating/unpulled (`TIMEOUT` / `BUS ERROR`).
- **PCIe / USB / SDHCI:** Enabled in the AP-DK04.1-C1 base DTS (`pcie@80000` with `perst-gpio=38`, `clkreq-gpio=39`, `wake-gpio=40`; `usb3@8a00000`; `usb2@6000000`; `sdhci@7824000` on `gpio22..33`). **Live-verified:** PCIe RC0 fails link init (`LTSSM_STATE:0x0`, unpopulated—disable in OpenWrt DTS), and `sdhci` muxes `gpio23..32` as `sdio` (`0x4906`) at boot until RADWIN overwrites `gpio23` (GPS reset) and `gpio24..33` (LEDs) via `/dev/mem`—**disable `sdhci` in OpenWrt DTS**.

### 4.3 Complete GPIO Map (IPQ4029 TLMM Base `0x01000000`, Stride `0x1000`)

| GPIO | Direction / Mux | Function | Source / Evidence |
| :---: | :--- | :--- | :--- |
| **8, 9** | `blsp_uart1` | GPS UART TX/RX (`/dev/ttyMSM1`, `serial@78b0000`) | `radwin.dts` (`serial1_pinmux`), `app1/scripts/load-ko` |
| **10** | Input (GPIO) | **GPS 1PPS input** | `DKPPSSignal::Is1PPSActive()` (`0x1d84a4`), `CGpioMgrDk::Init` (`0x8a0394`) |
| **12–15** | `blsp_spi0` | SPI0 (`st,l3gd20` gyro in DTS; verify if populated) | `radwin.dts` (`spi_0_pinmux`) |
| **16, 17** | `blsp_uart0` | Console UART TX/RX (`/dev/ttyMSM0`, `serial@78af000`) | `radwin.dts` (`serial0_pinmux`) |
| **18** | Input (GPIO) | **Dying Gasp (PoE power-fail sense)** | `CDakotaPowerFailDyingGasp::ReadPowerFailGpioIntoLocalMember()` (`0x1d9ce0`: `GetGpioValue(18)`) |
| **20, 21** | `blsp_i2c0` | I2C0 (DTS stock AP-DK04.1-C1; children disabled) | `radwin.dts` (`i2c_0_pinmux`) |
| **23** | Output (GPIO) | **GPS Power / Reset** (driven LOW then HIGH to turn on GPS; conflicts with unused DTS `sd_0_pinmux` `sd0`) | `app1/scripts/load-ko` (`0x1017000`/`0x1017004`), `InitGpsOn()` (`0x1d1354`) |
| **24, 25, 27–33** | Output (GPIO) | **9× Debug / IMKM Timing Test-Point GPIOs** (`gpio_id_map = [24, 33, 28, 29, 27, 32, 25, 30, 31]`, labeled "IMKM Leds Per Interrupt" in `rt_inter_mit.ko`; **no physical PCB LEDs populated** on the sealed `RW-2050-6HC5` ODU; overlaps unused DTS `sd_0_pinmux` & `sd-ldo-gpios`) | `app1/odu-ko/rt_inter_mit.ko` (`gpio_id_map`), `CGpioMgrDk::Init` (`0x76c948..0x76ca2c`), physical PCB inspection |
| **34, 35** | `blsp_i2c1` | I2C1 (DTS stock AP-DK04.1-C1; also unused `ts_0_pinmux`) | `radwin.dts` (`i2c_1_pinmux`) |
| **36, 40** | `led0`, `led4` | QCA `ledc@1937000` (`led0_pinmux`; note `GPIO 36..39` are also in `CGpioMgrDk::Init` output table `0x8a033c`) | `radwin.dts` (`led0_pinmux`), `CGpioMgrDk::Init` (`0x8a033c`) |
| **44, 45, 46** | Output (GPIO) | Bit-banged PLL SPI (`44=CLK`, `45=ENX`, `46=DATA`) | `app1/scripts/load-ko` (`0x102c000`–`0x102e000`), `app1/scripts/prod/write_pll.sh`, `CGpioMgrDk::Init` |
| **47** | Input (GPIO) | PLL Lock Detect (`GPIO_PLL_LOCK_DETECT`) | `app1/scripts/prod/check_detect.sh`, `CGpioMgrDk::Init` (`0x8a0394`) |
| **49** | Output (GPIO) | RF / PLL control (`QCA9890PLL::clr_gpio_49`, `DEBUG_SET/CLR/GET_GPIO_49`) | `app1/oduCompIPQLinux`, `CGpioMgrDk::Init` (`0x8a033c`) |
| **50** | Output (GPIO) | Unidentified output initialized in `CGpioMgrDk::Init` | `CGpioMgrDk::Init` (`0x8a033c`) |
| **52, 54** | Output (GPIO) | **Integrated antenna switching** (`load-ko` drives `GPIO 52 = 0`, `GPIO 54 = 1`) | `app1/scripts/load-ko` (`0x1034000`, `0x1036000`), `CGpioMgrDk::Init` |
| **61, 68** | Output (GPIO) | **Digital Step Attenuator (DCA)** control (0 dB attenuation = `0, 0`) | `app1/scripts/load-ko` (`0x103D000`, `0x1044000`), `CGpioMgrDk::Init` (`0x76cb40`, `0x76cb5c`) |
| **39, 43, 70** | Input (GPIO) | Unidentified inputs initialized in `CGpioMgrDk::Init` | `CGpioMgrDk::Init` (`0x8a0394`) |
| **Reset Button** | *None found* | No `gpio-keys` node in `radwin.dts`; `rootfs/etc/hotplug.d/button/50-wps..54-wps-extender` are stock QCA SDK leftovers. | `radwin.dts`, `rootfs/etc/hotplug.d/button/` |

> **Important Note on LEDs & Buzzer:** `BuzzerPortInit`, `Buzzer_on`, `Buzzer_off`, `oduHandleEthLeds`, and `SetGpsExternalAntenna` in `oduCompIPQLinux` are all 4-byte stub functions (`BX lr`) on Dakota, while the 9 LEDs (`GPIO 24, 25, 27–33`) are driven directly through TLMM `/dev/mem` (`CGpioMgrDk` / `rt_inter_mit.ko`), and `rootfs/etc/config/system` defines no `/sys/class/leds` entries.

### 4.4 NAND, MTD, `0:ART`, and UBI A/B Layout

#### Raw NAND Partition Table (`/soc/qcom,nand@7980000` in `radwin.dts`, verified against `boot/mtd*.bin`)
128 MB QPIC NAND (128 KiB eraseblock size `0x20000`, confirmed by `rootfs_data/etc/fw_env.config` and `0:ART` block layout):

| MTD | Label | Offset | Size (Hex) | Size | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `mtd0` | `0:SBL1` | `0x000000` | `0x080000` | 512 KiB | Secondary Boot Loader 1 (`boot/mtd0.bin`) |
| `mtd1` | `0:MIBIB` | `0x080000` | `0x060000` | 384 KiB | Partition table (`boot/mtd1.bin`) |
| `mtd2` | `0:BOOTCONFIG` | `0x0e0000` | `0x040000` | 256 KiB | Qualcomm bootconfig (`boot/mtd2.bin`) |
| `mtd3` | `0:QSEE` | `0x120000` | `0x0a0000` | 640 KiB | TrustZone (`CRM-TZ.BF.2.7-00063`, `boot/mtd3.bin`) |
| `mtd4` | `0:CDT` | `0x1c0000` | `0x080000` | 512 KiB | Configuration Data Table (`boot/mtd4.bin`) |
| `mtd5` | `0:DDRPARAMS` | `0x240000` | `0x080000` | 512 KiB | DDR training params (`boot/mtd5.bin`) |
| `mtd6` | `0:APPSBLENV` | `0x2c0000` | `0x080000` | 512 KiB | U-Boot env (`fw_env.config`: `/dev/mtd6 0x0 0x40000 0x20000 2`) |
| `mtd7` | `0:APPSBL` | `0x340000` | `0x100000` | 1 MiB | `ULCBoot_b0007_Dec 06 2016_08:33:35` (`boot/mtd7_APPSBL.bin`) |
| `mtd8` | `0:ART` | `0x440000` | `0x080000` | 512 KiB | **DO NOT ERASE:** Wi-Fi caldata + `HW_REV` + IP config (`boot/mtd8_ART.bin`) |
| `mtd9` | `rootfs` | `0x4c0000` | `0x7b00000` | 123 MiB | Single UBI container (`ubi0`) holding both A/B banks + shared volumes |

#### Exact `0:ART` (`mtd8`) Sub-Layout (from `app1/NET_CFG/FL_UTILS.sh`, verified in `boot/mtd8_ART.bin`)
- `0x001000` (`skip=128`, `bs=32`, `count=377` = 12,064 B): **`wifi0` (2.4 GHz) pre-caldata**
- `0x005000` (`skip=640`, `bs=32`, `count=377` = 12,064 B): **`wifi1` (5 GHz) pre-caldata**
- `0x032000` (`skip=6400`, `bs=32`, `count=1792` = 57,344 B): **`HW_REV`** ASCII key/value + MD5 (`Product_SN`, `Eth_Mac`, `Ant_PN`, `Product_PN`, `HW_Rev`, `HW_SW`, `HW_Cap`)
- `0x040000` (`skip=8192`, `bs=32`, `count=1792` = 57,344 B): Primary RADWIN network/IP config + MD5
- `0x060000` (`skip=12288`, `bs=32`, `count=1792` = 57,344 B): Backup RADWIN network/IP config + MD5

#### UBI Volume Table Inside `mtd9` (`rootfs`) (Live-Verified via `ubinfo -a`)
`ubi0`: LEB size `126,976` B (124 KiB), min I/O `2048` B, `984` total LEBs (`119.2 MiB`), `0` bad PEBs, `9` reserved PEBs, `0` free LEBs:

| UBI Device | Volume Name | Bank | Size (LEBs / Bytes) | Format / Role |
| :--- | :--- | :---: | :--- | :--- |
| `/dev/ubi0_0` | `kernel1` | Bank 1 | 38 LEBs (`4,825,088` B / **4.6 MiB**) | Raw OpenWrt **FIT image** (`images/kernel@1`, `images/fdt@1`, `configurations/config@1`; FIT size `3,070,868` B) |
| `/dev/ubi0_1` | `ubi_rootfs1` | Bank 1 | 166 LEBs (`21,078,016` B / **20.1 MiB**) | SquashFS rootfs mounted via `/dev/ubiblock0_1` |
| `/dev/ubi0_2` | `app1` | Bank 1 | 75 LEBs (`9,523,200` B / **9.1 MiB**) | SquashFS RADWIN app mounted via `/dev/ubiblock0_2` -> `/app` (with `/common/app` overlay) |
| `/dev/ubi0_3` | `kernel2` | Bank 2 | 38 LEBs (`4,825,088` B / **4.6 MiB**) | Bank 2 kernel FIT image (target for Phase 4 OpenWrt install) |
| `/dev/ubi0_4` | `ubi_rootfs2` | Bank 2 | 166 LEBs (`21,078,016` B / **20.1 MiB**) | Bank 2 SquashFS rootfs (plenty of space for OpenWrt + Python/Reticulum/`gpsd`/`chrony`) |
| `/dev/ubi0_5` | `app2` | Bank 2 | 75 LEBs (`9,523,200` B / **9.1 MiB**) | Bank 2 RADWIN app |
| `/dev/ubi0_6` | `rdw_common` | Shared | 323 LEBs (`41,013,248` B / **39.1 MiB**) | UBIFS mounted at `/common` (logs, `GPS/gps_vendor.txt`, `swu`, `/app` overlay) |
| `/dev/ubi0_7` | `rootfs_data` | Bank 1 | 45 LEBs (`5,713,920` B / **5.4 MiB**) | Writable UBIFS overlay for active bank (renamed `rootfs1_data` when Bank 2 is active) |
| `/dev/ubi0_8` | `rootfs2_data` | Bank 2 | 45 LEBs (`5,713,920` B / **5.4 MiB**) | Writable UBIFS overlay for Bank 2 |

#### Bootloader Flow & Reserved Memory Constraints
- **U-Boot (`boot/uboot_env.txt` & `boot/mtd7_APPSBL.bin`):**
  - `bootcmd=bootipq` reads `rdw_active_bank` (`1`), `rdw_current_bank` (`1`), `rdw_kernel` (`kernel`), `rdw_rootfs` (`ubi_rootfs`), `rdw_boot_attempts` (`2`), `rdw_boot_status` (`0`), `rdw_flags` (`0`).
  - Constructs kernel command line (seen in `radwin.dts` `/chosen/bootargs`):
    `dmac=25M isolcpus=1 nohz=off ubi.mtd=rootfs ubi.block=0,ubi_rootfs1 root=/dev/ubiblock0_1 rootfstype=squashfs rdw_flags=0 rootwait`
  - Loads FIT image from `ubi0:<rdw_kernel><bank>` and boots via `bootm` (`config@1`).
  - **TFTP / RAM testing:** `ipaddr=192.168.1.11`, `ethact=eth0`, `bootdelay=2`, `fdt_high=0x87000000`.
- **Reserved Memory (`radwin.dts` `/reserved-memory`):**
  - `rsvd1@87000000` (`0x87000000`–`0x87500000`, 5 MB, `no-map` — TrustZone/SMEM; **must be preserved in mainline OpenWrt DTS**; matches `fdt_high=0x87000000`).
  - `wifi_dump@87500000` (`0x87500000`–`0x87b00000`, 6 MB, `no-map`).
  - `rsvd2@87B00000` (`0x87b00000`–`0x88000000`, 5 MB, `no-map`).

---

## 5. Live-Board Verification Log & Remaining Open Questions

### Verified Live via UART Failsafe Shell (2026-12-23)
- **Bootloader (`ULCBoot`) & Unsigned FIT — CONFIRMED LIVE (Normal Boot Log):**
  - **NAND Chip:** `Winbond` (`Vendor = ef`, `Device = f1`, `ID = 9500f1ef` -> **Winbond W29N01GV**, 128 MiB, 2048 B page / subpage, 128 KiB PEB, VID offset 2048, data offset 4096). Confirmed no SPI-NOR flash (`ipq_spi: SPI Flash not found`).
  - **FIT Format & No Secure Boot:** `ULCBoot` loads `kernel1` to RAM `0x84000000` and boots standard **unsigned OpenWrt FIT** (`config@1`, `kernel@1` gzip, `Load/Entry = 0x80208000`, `fdt@1`), verifying only `crc32` + `sha1` hashes (`Verifying Hash Integrity ... crc32+ sha1+ OK`). Phase 3 RAM-only TFTP boot command: `tftpboot 0x84000000 <initramfs.itb> && bootm 0x84000000`.
- **GPS Live Output (`ttyMSM1`, `GPIO 23`) — CONFIRMED:** Pulsing `GPIO 23` LOW->HIGH (`devmem 0x1017000 32 0x200; devmem 0x1017004 32 0x0; devmem 0x1017004 32 0x2`) immediately produces **115200 8N1 NMEA 4.10** on `/dev/ttyMSM1` (`$GPGGA`, `$GNGLL`, `$GNGSA`, `$GQGSV`, `$GBGSV`, `$GAGSV`, `$GNRMC`, `$GNVTG`, `$GNZDA` — multi-constellation GPS + Galileo + BeiDou + QZSS) with **no proprietary `$PTWS*` init commands required**. Without an indoor 3D fix, `GPIO 10` (1PPS) remained LOW (`hi=0/500`).
- **MDIO / Ethernet PHYs — CONFIRMED:** `/sys/bus/mdio_bus/devices/90000.mdio:00..04/phy_id` all return **`0x004dd0b2`** (Qualcomm Atheros **QCA8075** internal Malibu 5-port Gigabit PSGMII PHY); MDIO/MDC pins verified on `GPIO 6`/`GPIO 7` (`0x4806`).
- **UBI & MTD Layout — CONFIRMED:** `/proc/mtd` matches `radwin.dts` exactly (`mtd0`–`mtd9`, 128 KiB eraseblock). `ubinfo -a` confirms 0 bad PEBs and exact Bank 1/2 sizes (`kernel2` = 4.6 MiB, `ubi_rootfs2` = 20.1 MiB, `rootfs2_data` = 5.4 MiB, `rdw_common` = 39.1 MiB).
- **Gyro (`spi0.0`), PCIe, & I2C — CONFIRMED UNPOPULATED:** Built-in `st-gyro-spi` driver did not bind `spi0.0` (matches `HW_Cap` bit 18 = Gyro not supported); PCIe RC0 failed link training (`LTSSM_STATE:0x0`); `i2c-0` had no devices on `0x30–0x37`/`0x50–0x5f` and `i2c-1` timed out (floating).
- **Physical LEDs — CONFIRMED NONE ON PCB (Ethernet Jack Only):** Physical inspection confirmed the sealed waterproof ODU PCB has no discrete status/RSSI LEDs—only the RJ45 Ethernet jack LEDs (driven by QCA8075 PHY / `ess-switch@c000000`). The 9 GPIOs (`24, 25, 27–33`) in `rt_inter_mit.ko` (`gpio_id_map`) are internal lab/debug timing pins ("IMKM Leds Per Interrupt"), and `oduHandleEthLeds`/`Buzzer*` are 4-byte stubs.
- **Failsafe TLMM Snapshot (`GPIO 0..69`):** Confirmed `GPIO 50` (`0x200:0x3`) and `GPIO 47` (`0x4A01:0x3`) are driven Output HIGH by U-Boot; `GPIO 23..32` are muxed as `sdio` (`0x4906`) by DTS `sdhci` (confirming `sdhci` must be disabled in OpenWrt DTS); `GPIO 52..69` start in `func=1` (`qpic_pad`).

### Remaining Open Questions (for Live Normal Boot / Phase 3)

1. **5 GHz RF Front-End Switching & Attenuator Behavior (`wifi1` under mainline `ath10k`):**
   - `load-ko` sets `GPIO 52 = 0` and `GPIO 54 = 1` (*Integrated antenna switching*), and `CGpioMgrDk::Init` configures `GPIO 61`, `GPIO 68` (DCA digital attenuator), `GPIO 49` (`QCA9890PLL`), and `GPIO 50`. Note that in failsafe boot `GPIO 52..69` start muxed as `func=1` (`qpic_pad`), so we should capture the TLMM state of `GPIO 44–69` during a **normal boot** (with `oduCompIPQLinux` running) and verify `wifi1` (`a800000.wifi`) TX/RX RSSI under OpenWrt `initramfs`.
2. **External Bit-Banged PLL (`GPIO 44–47`) Presence:**
   - Are the external PLL (`write_pll.sh`) and lock-detect (`GPIO 47`, currently Output HIGH in failsafe) populated on this 5.8 GHz `RW-2050-6HC5` (`710H`) PCB, or only on band-translated SKUs? Verify via normal-boot TLMM dump or PCB inspection.
3. **Physical Ethernet Link & Switch Port 5 (`PHY4`) Verification:**
   - Once the 24V passive PoE injector arrives, confirm physical link-up on Switch Port 5 (`ethernet-phy@4`) -> `eth0` and test TFTP load to `0x84000000` + `bootm 0x84000000` in `ULCBoot`.
4. **Physical Reset Button / Unidentified Inputs (`GPIO 39, 43, 70`):**
   - No `gpio-keys` exist in `radwin.dts`. Check whether a hidden button/reed switch or PoE-cycle recovery maps to `GPIO 39`, `43`, `70`, or `GPIO 18` (Dying Gasp).
5. **1PPS Pulse Polarity/Width (`GPIO 10`) with Sky View:**
   - Re-test `GPIO 10` once the GPS antenna has a 3D fix outdoors/near a window to confirm 1PPS active-high pulse width for OpenWrt `pps-gpio` + `chrony`.
