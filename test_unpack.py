import struct
import unittest
from unpack import decode


class Decoder(unittest.TestCase):
    def sample(self):
        data = bytearray(80)
        data[:2] = b'MZ'
        data[28:32] = b'LZ91'
        struct.pack_into('<H', data, 8, 2)
        struct.pack_into('<H', data, 22, 2)
        struct.pack_into('<5H', data, 64, 1, 2, 3, 4, 2)
        data[32:39] = bytes([65, 0, 65, 255, 0, 0, 0])
        return data

    def test_overlap(self):
        self.assertEqual(decode(self.sample()), (b'AAA', '0002:0001', '0004:0003'))

    def test_bad_offset(self):
        data = self.sample()
        data[35] = 250
        with self.assertRaises(ValueError):
            decode(data)

    def test_wrong_format(self):
        with self.assertRaises(ValueError):
            decode(bytes(80))
