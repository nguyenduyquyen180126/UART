import pya
ly = pya.Layout()
ly.read("/home/vietanh/Downloads/code/UART/UART/nonscan_opt_full_flow/tinytapeout_nonscan_opt/tt_submission/tt_um_hust_apb_uart.gds")
top = ly.top_cell()
bbox = top.dbbox()
print(f"Top cell: {top.name}")
print(f"Die bbox: {bbox.left:.3f} {bbox.bottom:.3f} -> {bbox.right:.3f} {bbox.top:.3f} (W={bbox.width():.3f} um, H={bbox.height():.3f} um)")
for l_num, d_num, label in [(72, 20, "met5.drawing"), (72, 16, "met5.pin"), (72, 5, "met5.label")]:
    li = ly.find_layer(l_num, d_num)
    cnt = top.shapes(li).size() if li is not None else 0
    print(f"Layer {label} ({l_num}/{d_num}): shapes={cnt}")
