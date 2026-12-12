import numpy as np
import serial 
import time



UART_PORT = 'COM3'
BAUD_RATE=115200

try:
    ser=serial.Serial(UART_PORT,BAUD_RATE,timeout=2)
    print(f"Successfully connected to the port {UART_PORT}...")

except Exception as e:
    print(f"Failed to connect to the UART: {e}")
    exit()


def compute_3x3(A_block,B_block):
    A_flat=A_block.flatten().astype(np.int8)
    B_flat=B_block.T.flatten().astype(np.int8)

    ser.write(b'\xB0')
    ser.write(B_flat.tobytes())


    ser.write(b'\xA0')
    ser.write(A_flat.tobytes())


    raw_bytes = ser.read(23)
    if len(raw_bytes) != 23:
        print("Error: Did not receive full 23 bytes from FPGA!")
        return np.zeros((3, 3), dtype=int)


    massive_int=int.from_bytes(raw_bytes,byteorder='little')
    C_flat=np.zeros(9,dtype=int)

    for i in range(9):
        C_flat[i]=(massive_int>>(i*20)) & 0xFFFFF
    return C_flat.reshape((3,3))




def main():
    print("Generating the dummy 9x9 matrices....")

    A_matrix=np.random.randint(1,10,size=(9,9))
    B_matrix=np.random.randint(1,10,size=(9,9))
    C_matrix=np.zeros((9,9),dtype=int)


    print("Starting matrix Multiplication block by block")

    for i in range(3):
        for j in range(3):
            C_block_accumulator=np.zeros((3,3),dtype=int)

            for k in range(3):
                A_block=A_matrix[i*3:(i+1)*3,k*3:(k+1)*3]
                B_block=B_matrix[k*3:(k+1)*3,j*3:(j+1)*3]

                print(f"Sending A_{i}{k} and B_{k}{j} for the calcaultion...")
                result=compute_3x3(A_block,B_block)
                C_block_accumulator+=result

            C_matrix[i*3:(i+1)*3, j*3:(j+1)*3] = C_block_accumulator
            print(f"Calcualted the block C_{i}{j} successfully...")

    print("\n===Final 9x9 result===")
    print(C_matrix)

    print("\n=== VERIFICATION (Numpy Software Math) ===")
    print(np.dot(A_matrix, B_matrix))

    ser.close()


if __name__=="__main__":
    main()


