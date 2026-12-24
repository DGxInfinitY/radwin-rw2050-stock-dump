import os
import struct
f = open('/tmp/swu/backUp/output.bin','wb')
f.write(struct.pack('l',os.path.getsize('/tmp/swu/backUp/metadata.swe')))
f.close()

