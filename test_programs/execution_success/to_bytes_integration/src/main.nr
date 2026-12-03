// This test is not truly field-agnostic, it basically adds Golilocks hardcode to already
// existing BN254 hardcode
fn main(x: u32, a: [u8; 32]) {
    let y: Field = 2040124;
    let be_byte_array: [u8; 31] = y.to_be_bytes();
    let le_byte_array: [u8; 31] = (Field::from(x)).to_le_bytes();

    assert(le_byte_array[0] == 60);
    assert(le_byte_array[0] == be_byte_array[30]);
    assert(le_byte_array[1] == be_byte_array[29]);
    assert(le_byte_array[2] == be_byte_array[28]);

    let z = 0 - 1;
    let p_bytes = std::field::modulus_le_bytes();
    let z_bytes: [u8; 32] = z.to_le_bytes();
    assert(p_bytes[byte_index()] == z_bytes[byte_index()]);
    assert(p_bytes[0] == z_bytes[0] as u8 + 1);

    let p_bits = std::field::modulus_le_bits();
    let z_bits: [bool; 254] = z.to_le_bits();
    assert(!z_bits[0]);
    assert(p_bits[bit_index()] == z_bits[bit_index()]);

    let _: [bool; 254] = top_bit_element(a).to_le_bits();
}

#[field(bn254)]
fn byte_index() -> u32 {
    10
}

#[field(not(bn254))]
fn byte_index() -> u32 {
    5
}

#[field(bn254)]
fn bit_index() -> u32 {
    100
}

#[field(not(bn254))]
fn bit_index() -> u32 {
    50
}

#[field(bn254)]
fn top_bit_element(a: [u8; 32]) -> Field {
    Field::from_le_bytes_checked(a)
}

// `a[31]` is 2^5, so this is 2^(n - 1) for a modulus of n bits.
#[field(not(bn254))]
fn top_bit_element(a: [u8; 32]) -> Field {
    let mut element = Field::from(a[31]);
    for _ in 0..(std::field::modulus_num_bits() - 6) {
        element *= 2;
    }
    element
}
