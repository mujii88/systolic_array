import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, ClockCycles
import numpy as np

async def send_byte(dut, is_weight, data_byte):

    dut.load.value = 1 if is_weight else 0
    dut.in_data.value = int(data_byte)
    dut.in_valid.value = 1
    
    await RisingEdge(dut.clk)
    dut.in_valid.value = 0   

@cocotb.test()
async def test_systolic_array(dut):
  
    

    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())

 
    dut.rst.value = 0
    dut.in_valid.value = 0
    dut.load.value = 0
    dut.in_data.value = 0
    await ClockCycles(dut.clk, 5)
    dut.rst.value = 1
    await ClockCycles(dut.clk, 5)

    print("\n--- Generating Dummy Matrices ---")
    A_matrix = np.random.randint(1, 10, size=(9, 9))
    B_matrix = np.random.randint(1, 10, size=(9, 9))
    C_matrix = np.zeros((9, 9), dtype=int)

    for i in range(3):
        for j in range(3):
            C_block_accumulator = np.zeros((3, 3), dtype=int)
            
            for k in range(3):
                A_block = A_matrix[i*3:(i+1)*3, k*3:(k+1)*3]
                B_block = B_matrix[k*3:(k+1)*3, j*3:(j+1)*3]
          
                A_flat = A_block.flatten()
                B_flat = B_block.T.flatten()

  
                await send_byte(dut, is_weight=True, data_byte=0)
                
     
                for byte in B_flat:
                    await send_byte(dut, is_weight=True, data_byte=byte)
   
                await send_byte(dut, is_weight=False, data_byte=0)
        
                for byte in A_flat:
                    await send_byte(dut, is_weight=False, data_byte=byte)

            
                raw_bytes = bytearray()
                
            
                while len(raw_bytes) < 23:
                    await RisingEdge(dut.clk)
                 
                    if dut.out_valid.value == 1:
                        raw_bytes.append(int(dut.out_data.value))

            
                massive_int = int.from_bytes(raw_bytes, byteorder='little')
                C_flat = np.zeros(9, dtype=int)
                for x in range(9):
                    C_flat[x] = (massive_int >> (x * 20)) & 0xFFFFF
                
                C_block_accumulator += C_flat.reshape((3, 3))
                
            C_matrix[i*3:(i+1)*3, j*3:(j+1)*3] = C_block_accumulator
            print(f"Calculated Block C_{i}{j} Successfully!")

    print("\n=== FPGA HARDWARE RESULT ===")
    print(C_matrix)

    print("\n=== NUMPY SOFTWARE VERIFICATION ===")
    print(np.dot(A_matrix, B_matrix))
    
   
    assert np.array_equal(C_matrix, np.dot(A_matrix, B_matrix)), "Hardware mismatch!"
    print("\nSUCCESS! Verilog Architecture is 100% Mathematically Accurate!")