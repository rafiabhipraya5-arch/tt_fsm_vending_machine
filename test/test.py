import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles


def pack_ui(any_key=0, enter=0, back=0, cancel=0, kode_valid=0, kembalian_done=0, motor_done=0, uang_msb=0):
    return (
        (any_key & 1) << 0
        | (enter & 1) << 1
        | (back & 1) << 2
        | (cancel & 1) << 3
        | (kode_valid & 1) << 4
        | (kembalian_done & 1) << 5
        | (motor_done & 1) << 6
        | (uang_msb & 1) << 7
    )


@cocotb.test()
async def test_vending_fsm(dut):
    dut._log.info("Start FSM Vending Machine Test")

    clock = Clock(dut.clk, 10, units="us")
    cocotb.start_soon(clock.start())

    # 1. Reset awal
    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 5)
    dut.rst_n.value = 1
    await ClockCycles(dut.clk, 2)

    # Cek S0_IDLE (state = 0)
    assert (int(dut.uo_out.value) & 0x7) == 0

    # 2. S0_IDLE -> S1_INPUT_BARANG (any_key = 1)
    dut.ui_in.value = pack_ui(any_key=1)
    await ClockCycles(dut.clk, 1)
    dut.ui_in.value = 0
    await ClockCycles(dut.clk, 1)
    assert (int(dut.uo_out.value) & 0x7) == 1

    # 3. S1_INPUT_BARANG -> S2_JUMLAH_BARANG (kode_in = 2 pada uio_in[3:0], kode_valid = 1, enter = 1)
    dut.uio_in.value = 2
    dut.ui_in.value = pack_ui(kode_valid=1, enter=1)
    await ClockCycles(dut.clk, 1)
    dut.ui_in.value = 0
    await ClockCycles(dut.clk, 1)
    assert (int(dut.uo_out.value) & 0x7) == 2

    # 4. S2_JUMLAH_BARANG -> S3_INPUT_UANG (qty_in = 3 pada uio_in[7:4] -> 3 << 4 = 48, enter = 1)
    # harga_satuan = 10, sehingga total_harga = 10 * 3 = 30
    dut.uio_in.value = (3 << 4)
    dut.ui_in.value = pack_ui(enter=1)
    await ClockCycles(dut.clk, 1)
    dut.ui_in.value = 0
    await ClockCycles(dut.clk, 1)
    assert (int(dut.uo_out.value) & 0x7) == 3

    # 5. S3_INPUT_UANG -> S4_VALIDASI_UANG (uang_in = 50 -> uang_msb=0, uio_in[6:0]=50, enter = 1)
    dut.uio_in.value = 50
    dut.ui_in.value = pack_ui(enter=1, uang_msb=0)
    await ClockCycles(dut.clk, 1)
    dut.ui_in.value = 0
    await ClockCycles(dut.clk, 1)
    assert (int(dut.uo_out.value) & 0x7) == 4

    # 6. S4_VALIDASI_UANG -> S5_KELUARKAN_KEMBALIAN (50 >= 30, kembalian = 20)
    await ClockCycles(dut.clk, 1)
    uo = int(dut.uo_out.value)
    assert (uo & 0x7) == 5              # state S5
    assert ((uo >> 3) & 1) == 1        # start_kembalian aktif 1 clock
    assert ((uo >> 7) & 1) == 1        # kembalian != 0

    # 7. S5_KELUARKAN_KEMBALIAN -> S6_KELUARKAN_BARANG (kembalian_done = 1)
    dut.ui_in.value = pack_ui(kembalian_done=1)
    await ClockCycles(dut.clk, 1)
    dut.ui_in.value = 0
    await ClockCycles(dut.clk, 1)
    uo = int(dut.uo_out.value)
    assert (uo & 0x7) == 6              # state S6
    assert ((uo >> 4) & 1) == 1        # start_motor aktif 1 clock

    # 8. S6_KELUARKAN_BARANG -> S0_IDLE (motor_done = 1)
    dut.ui_in.value = pack_ui(motor_done=1)
    await ClockCycles(dut.clk, 1)
    dut.ui_in.value = 0
    await ClockCycles(dut.clk, 1)
    assert (int(dut.uo_out.value) & 0x7) == 0

    dut._log.info("All FSM Vending Machine tests passed!")
