#[field(bn254)]
pub mod bn254;
use crate::{convert::{From, UnsafeFrom}, runtime::is_unconstrained, static_assert};

impl Field {
    /// Asserts that `self` can be represented in `bit_size` bits.
    ///
    /// `BIT_SIZE` must be less than the number of bits in the field modulus.
    ///
    /// Example:
    ///
    /// ```noir
    /// let x: Field = 255;
    /// x.assert_max_bit_size::<8>();
    /// ```
    ///
    /// # Failures
    /// Causes a constraint failure for `Field` values exceeding `2^{bit_size}`.
    ///
    /// ```noir should_fail
    /// let x: Field = 256;
    /// // Fails: 256 needs 9 bits.
    /// x.assert_max_bit_size::<8>();
    /// ```
    // docs:start:assert_max_bit_size
    pub fn assert_max_bit_size<let BIT_SIZE: u32>(self) {
        // docs:end:assert_max_bit_size
        static_assert(
            BIT_SIZE < MODULUS_BITS,
            "BIT_SIZE must be less than modulus_num_bits",
        );
        __assert_max_bit_size(self, BIT_SIZE);
    }

    /// Decomposes `self` into its little endian bit decomposition as a `[bool; N]` array.
    /// This array will be zero padded should not all bits be necessary to represent `self`.
    /// `N` may exceed the number of bits required to represent the field modulus: the bits
    /// past those are zero.
    ///
    /// Example:
    ///
    /// ```noir
    /// let bits: [bool; 8] = 2.to_le_bits();
    /// assert_eq(bits, [false, true, false, false, false, false, false, false]);
    /// ```
    ///
    /// # Failures
    /// Causes a constraint failure for `Field` values exceeding `2^N` as the resulting array will not
    /// be able to represent the original `Field`.
    ///
    /// # Safety
    /// The bit decomposition returned is canonical and is guaranteed to not overflow the modulus.
    // docs:start:to_le_bits
    pub fn to_le_bits<let N: u32>(self: Self) -> [bool; N] {
        // docs:end:to_le_bits
        let bits = __to_le_bits(self);
        // The number of leading bits that may be non-zero.
        let kept = if N < MODULUS_BITS { N } else { MODULUS_BITS };

        if !is_unconstrained() {
            // Ensure that the byte decomposition does not overflow the modulus
            let p = modulus_le_bits();
            // The decomposition is only bound to `self` modulo the field, so a bit past the
            // modulus's own has to be held to zero for the bits below it to be the canonical ones.
            for i in kept..N {
                assert(!bits[i]);
            }
            let mut ok = bits.len() < p.len();
            for i in 0..kept {
                if !ok {
                    if (bits[kept - 1 - i] != p[kept - 1 - i]) {
                        assert(p[kept - 1 - i]);
                        ok = true;
                    }
                }
            }
            assert(ok);
        }

        if N <= MODULUS_BITS {
            bits
        } else {
            // A field element has no bits past the modulus's own, so those are zero.
            let mut result = [false; N];
            for i in 0..kept {
                result[i] = bits[i];
            }
            result
        }
    }

    /// Decomposes `self` into its big endian bit decomposition as a `[bool; N]` array.
    /// This array will be zero padded should not all bits be necessary to represent `self`.
    /// `N` may exceed the number of bits required to represent the field modulus: the bits
    /// past those are zero.
    ///
    /// Example:
    ///
    /// ```noir
    /// let bits: [bool; 8] = 2.to_be_bits();
    /// assert_eq(bits, [false, false, false, false, false, false, true, false]);
    /// ```
    ///
    /// # Failures
    /// Causes a constraint failure for `Field` values exceeding `2^N` as the resulting array will not
    /// be able to represent the original `Field`.
    ///
    /// # Safety
    /// The bit decomposition returned is canonical and is guaranteed to not overflow the modulus.
    // docs:start:to_be_bits
    pub fn to_be_bits<let N: u32>(self: Self) -> [bool; N] {
        // docs:end:to_be_bits
        let bits = __to_be_bits(self);
        // The number of trailing bits that may be non-zero.
        let kept = if N < MODULUS_BITS { N } else { MODULUS_BITS };

        if !is_unconstrained() {
            // Ensure that the decomposition does not overflow the modulus
            let p = modulus_be_bits();
            // The decomposition is only bound to `self` modulo the field, so a bit past the
            // modulus's own has to be held to zero for the bits below it to be the canonical ones.
            for i in 0..N - kept {
                assert(!bits[i]);
            }
            let mut ok = bits.len() < p.len();
            for i in 0..kept {
                if !ok {
                    if (bits[N - kept + i] != p[i]) {
                        assert(p[i]);
                        ok = true;
                    }
                }
            }
            assert(ok);
        }

        if N <= MODULUS_BITS {
            bits
        } else {
            // A field element has no bits past the modulus's own, so those are zero.
            let mut result = [false; N];
            for i in 0..kept {
                result[N - 1 - i] = bits[N - 1 - i];
            }
            result
        }
    }

    /// Decomposes `self` into its little endian byte decomposition as a `[u8;N]` array
    /// This array will be zero padded should not all bytes be necessary to represent `self`.
    /// `N` may exceed the number of bytes required to represent the field modulus: the bytes
    /// past those are zero.
    ///
    /// Example:
    ///
    /// ```noir
    /// let bytes: [u8; 4] = 0x01020304.to_le_bytes();
    /// assert_eq(bytes, [4, 3, 2, 1]);
    /// ```
    ///
    /// # Failures
    ///  The length N of the array must be big enough to contain all the bytes of the 'self'
    ///
    /// # Safety
    /// The result is ensured to be the canonical decomposition of the field element
    // docs:start:to_le_bytes
    pub fn to_le_bytes<let N: u32>(self: Self) -> [u8; N] {
        // docs:end:to_le_bytes
        // Compute the byte decomposition
        let bytes = self.to_le_radix(256);
        // The number of leading bytes that may be non-zero.
        let kept = if N < MODULUS_BYTES { N } else { MODULUS_BYTES };

        if !is_unconstrained() {
            // Ensure that the byte decomposition does not overflow the modulus
            let p = modulus_le_bytes();
            // The decomposition is only bound to `self` modulo the field, so a byte past the
            // modulus's own has to be held to zero for the bytes below it to be the canonical ones.
            for i in kept..N {
                assert(bytes[i] == 0);
            }
            let mut ok = bytes.len() < p.len();
            for i in 0..kept {
                if !ok {
                    if (bytes[kept - 1 - i] != p[kept - 1 - i]) {
                        assert(bytes[kept - 1 - i] < p[kept - 1 - i]);
                        ok = true;
                    }
                }
            }
            assert(ok);
        }

        if N <= MODULUS_BYTES {
            bytes
        } else {
            // A field element has no bytes past the modulus's own, so those are zero.
            let mut result = [0; N];
            for i in 0..kept {
                result[i] = bytes[i];
            }
            result
        }
    }

    /// Decomposes `self` into its big endian byte decomposition as a `[u8;N]` array
    /// This array will be zero padded should not all bytes be necessary to represent `self`.
    /// `N` may exceed the number of bytes required to represent the field modulus: the bytes
    /// past those are zero.
    ///
    /// Example:
    ///
    /// ```noir
    /// let bytes: [u8; 4] = 0x01020304.to_be_bytes();
    /// assert_eq(bytes, [1, 2, 3, 4]);
    /// ```
    ///
    /// # Failures
    ///  The length N of the array must be big enough to contain all the bytes of the 'self'
    ///
    /// # Safety
    /// The result is ensured to be the canonical decomposition of the field element
    // docs:start:to_be_bytes
    pub fn to_be_bytes<let N: u32>(self: Self) -> [u8; N] {
        // docs:end:to_be_bytes
        // Compute the byte decomposition
        let bytes = self.to_be_radix(256);
        // The number of trailing bytes that may be non-zero.
        let kept = if N < MODULUS_BYTES { N } else { MODULUS_BYTES };

        if !is_unconstrained() {
            // Ensure that the byte decomposition does not overflow the modulus
            let p = modulus_be_bytes();
            // The decomposition is only bound to `self` modulo the field, so a byte past the
            // modulus's own has to be held to zero for the bytes below it to be the canonical ones.
            for i in 0..N - kept {
                assert(bytes[i] == 0);
            }
            let mut ok = bytes.len() < p.len();
            for i in 0..kept {
                if !ok {
                    if (bytes[N - kept + i] != p[i]) {
                        assert(bytes[N - kept + i] < p[i]);
                        ok = true;
                    }
                }
            }
            assert(ok);
        }

        if N <= MODULUS_BYTES {
            bytes
        } else {
            // A field element has no bytes past the modulus's own, so those are zero.
            let mut result = [0; N];
            for i in 0..kept {
                result[N - 1 - i] = bytes[N - 1 - i];
            }
            result
        }
    }

    fn to_le_radix<let N: u32>(self: Self, radix: u32) -> [u8; N] {
        // Brillig does not need an immediate radix
        if !crate::runtime::is_unconstrained() {
            static_assert(1 < radix, "radix must be greater than 1");
            static_assert(radix <= 256, "radix must be less than or equal to 256");
            static_assert(radix & (radix - 1) == 0, "radix must be a power of 2");
        }
        __to_le_radix(self, radix)
    }

    fn to_be_radix<let N: u32>(self: Self, radix: u32) -> [u8; N] {
        // Brillig does not need an immediate radix
        if !crate::runtime::is_unconstrained() {
            static_assert(1 < radix, "radix must be greater than 1");
            static_assert(radix <= 256, "radix must be less than or equal to 256");
            static_assert(radix & (radix - 1) == 0, "radix must be a power of 2");
        }
        __to_be_radix(self, radix)
    }

    /// Returns `self` raised to the power `exponent`.
    ///
    /// `exponent` must be less than `2^32`. The power is computed by square-and-multiply over the
    /// exponent's 32 bits, so the circuit size doesn't depend on the value of `exponent`.
    ///
    /// Example:
    ///
    /// ```noir
    /// assert_eq(2.pow_32(10), 1024);
    /// ```
    ///
    /// # Failures
    ///
    /// Fails if `exponent` is `2^32` or more.
    pub fn pow_32(self, exponent: Field) -> Field {
        let mut r: Field = 1;
        let b: [bool; 32] = exponent.to_le_bits();

        for i in 1..33 {
            r *= r;
            r = (b[32 - i] as Field) * (r * self) + (1 - b[32 - i] as Field) * r;
        }
        r
    }

    /// Returns `true` if `self`, as an integer in `0..p`, is odd.
    ///
    /// This is the `sgn0` function used by hash-to-curve standards. Because `p` is odd, `-x` and
    /// `x` have different parities for every nonzero `x`.
    ///
    /// Example:
    ///
    /// ```noir
    /// assert(3.sgn0());
    /// assert(!4.sgn0());
    /// // -1 is p - 1, which is even.
    /// assert(!(-1).sgn0());
    /// ```
    pub fn sgn0(self) -> bool {
        u8::unsafe_from(self) % 2 == 1
    }

    /// Returns `true` if `self` is less than `another`, comparing them as integers in `0..p`.
    ///
    /// `Field` supports `==` and `!=`, but not the ordering operators `<`, `<=`, `>` and `>=`, and
    /// doesn't implement [`crate::cmp::Ord`]; this and [`Field::gt`] are how to order field
    /// elements. The result is fully constrained. Field arithmetic wraps around, so `-1` is the
    /// largest field element.
    ///
    /// Example:
    ///
    /// ```noir
    /// assert(1.lt(2));
    /// assert(!2.lt(2));
    /// assert(!(-1).lt(1));
    /// ```
    pub fn lt(self, another: Field) -> bool {
        if is_unconstrained() {
            // Safety: unconstrained context
            unsafe {
                field_less_than(self, another)
            }
        } else {
            let (x_lo, x_hi) = ordering_limbs(self);
            let (y_lo, y_hi) = ordering_limbs(another);
            let low_borrow = subtract_ordering_limbs(x_lo, y_lo, 0);
            subtract_ordering_limbs(x_hi, y_hi, low_borrow as Field)
        }
    }

    /// Returns `true` if `self` is greater than `another`, comparing them as integers in `0..p`.
    ///
    /// Example:
    ///
    /// ```noir
    /// assert(2.gt(1));
    /// assert(!2.gt(2));
    /// assert((-1).gt(1));
    /// ```
    pub fn gt(self, another: Field) -> bool {
        another.lt(self)
    }

    /// Convert a little endian byte array to a field element.
    ///
    /// The result is the integer the bytes encode, reduced modulo the field modulus: an input at
    /// or above the modulus silently wraps around. `N` is not limited, and the bytes past those
    /// required to represent the field modulus need not be zero. Use
    /// [`Field::from_le_bytes_checked`] to reject an input that is not canonical.
    ///
    /// Example:
    ///
    /// ```noir
    /// assert_eq(Field::from_le_bytes([4, 3, 2, 1]), 0x01020304);
    /// ```
    // docs:start:from_le_bytes
    pub fn from_le_bytes<let N: u32>(bytes: [u8; N]) -> Field {
        // docs:end:from_le_bytes
        let mut v = 1;
        let mut result = 0;

        for i in 0..N {
            result += Field::from(bytes[i]) * v;
            v = v * 256;
        }
        result
    }

    /// Convert a big endian byte array to a field element.
    ///
    /// The result is the integer the bytes encode, reduced modulo the field modulus: an input at
    /// or above the modulus silently wraps around. `N` is not limited, and the bytes past those
    /// required to represent the field modulus need not be zero. Use
    /// [`Field::from_be_bytes_checked`] to reject an input that is not canonical.
    ///
    /// Example:
    ///
    /// ```noir
    /// assert_eq(Field::from_be_bytes([1, 2, 3, 4]), 0x01020304);
    /// ```
    // docs:start:from_be_bytes
    pub fn from_be_bytes<let N: u32>(bytes: [u8; N]) -> Field {
        // docs:end:from_be_bytes
        let mut v = 1;
        let mut result = 0;

        for i in 0..N {
            result += Field::from(bytes[N - 1 - i]) * v;
            v = v * 256;
        }
        result
    }

    /// Convert a little endian byte array to a field element, asserting that the input is a
    /// canonical representation (strictly less than the field modulus).
    /// `N` may exceed the number of bytes required to represent the field modulus: the bytes
    /// past those must be zero.
    ///
    /// Example:
    ///
    /// ```noir
    /// assert_eq(Field::from_le_bytes_checked([4, 3, 2, 1]), 0x01020304);
    /// ```
    ///
    /// # Failures
    /// Causes a constraint failure if `bytes` encodes a value greater than or equal to the
    /// field modulus.
    // docs:start:from_le_bytes_checked
    pub fn from_le_bytes_checked<let N: u32>(bytes: [u8; N]) -> Field {
        // docs:end:from_le_bytes_checked
        let p = modulus_le_bytes();
        // The number of leading bytes that may be non-zero.
        let kept = if N < MODULUS_BYTES { N } else { MODULUS_BYTES };
        // A non-zero byte past the modulus's own encodes a value above the modulus.
        for i in kept..N {
            assert(bytes[i] == 0, "input bytes are not a canonical field representation");
        }
        let mut ok = N < p.len();
        for i in 0..kept {
            if !ok {
                if bytes[kept - 1 - i] != p[kept - 1 - i] {
                    assert(
                        bytes[kept - 1 - i] < p[kept - 1 - i],
                        "input bytes are not a canonical field representation",
                    );
                    ok = true;
                }
            }
        }
        assert(ok, "input bytes are not a canonical field representation");
        Field::from_le_bytes(bytes)
    }

    /// Convert a big endian byte array to a field element, asserting that the input is a
    /// canonical representation (strictly less than the field modulus).
    /// `N` may exceed the number of bytes required to represent the field modulus: the bytes
    /// past those must be zero.
    ///
    /// Example:
    ///
    /// ```noir
    /// assert_eq(Field::from_be_bytes_checked([1, 2, 3, 4]), 0x01020304);
    /// ```
    ///
    /// # Failures
    /// Causes a constraint failure if `bytes` encodes a value greater than or equal to the
    /// field modulus.
    // docs:start:from_be_bytes_checked
    pub fn from_be_bytes_checked<let N: u32>(bytes: [u8; N]) -> Field {
        // docs:end:from_be_bytes_checked
        let p = modulus_be_bytes();
        // The number of trailing bytes that may be non-zero.
        let kept = if N < MODULUS_BYTES { N } else { MODULUS_BYTES };
        // A non-zero byte past the modulus's own encodes a value above the modulus.
        for i in 0..N - kept {
            assert(bytes[i] == 0, "input bytes are not a canonical field representation");
        }
        let mut ok = N < p.len();
        for i in 0..kept {
            if !ok {
                if bytes[N - kept + i] != p[i] {
                    assert(
                        bytes[N - kept + i] < p[i],
                        "input bytes are not a canonical field representation",
                    );
                    ok = true;
                }
            }
        }
        assert(ok, "input bytes are not a canonical field representation");
        Field::from_be_bytes(bytes)
    }
}

#[builtin(apply_range_constraint)]
fn __assert_max_bit_size(value: Field, bit_size: u32) {}

// `_radix` must be less than 256
#[builtin(to_le_radix)]
fn __to_le_radix<let N: u32>(value: Field, radix: u32) -> [u8; N] {}

// `_radix` must be less than 256
#[builtin(to_be_radix)]
fn __to_be_radix<let N: u32>(value: Field, radix: u32) -> [u8; N] {}

/// Decomposes `self` into its little endian bit decomposition as a `[bool; N]` array.
/// This array will be zero padded should not all bits be necessary to represent `self`.
///
/// # Failures
/// Causes a constraint failure for [`Field`] values exceeding `2^N` as the resulting array will not
/// be able to represent the original `Field`.
///
/// # Safety
/// Values of `N` equal to or greater than the number of bits necessary to represent the `Field` modulus
/// (e.g. 254 for the BN254 field) allow for multiple bit decompositions. This is due to how the `Field` will
/// wrap around due to overflow when verifying the decomposition.
#[builtin(to_le_bits)]
fn __to_le_bits<let N: u32>(value: Field) -> [bool; N] {}

/// Decomposes `self` into its big endian bit decomposition as a `[bool; N]` array.
/// This array will be zero padded should not all bits be necessary to represent `self`.
///
/// # Failures
/// Causes a constraint failure for [`Field`] values exceeding `2^N` as the resulting array will not
/// be able to represent the original `Field`.
///
/// # Safety
/// Values of `N` equal to or greater than the number of bits necessary to represent the `Field` modulus
/// (e.g. 254 for the BN254 field) allow for multiple bit decompositions. This is due to how the `Field` will
/// wrap around due to overflow when verifying the decomposition.
#[builtin(to_be_bits)]
fn __to_be_bits<let N: u32>(value: Field) -> [bool; N] {}

/// Returns the number of bits in the field modulus: 254 for BN254.
///
/// This is a `comptime` function: the value is computed at compile time for the field being
/// compiled for. The example shows the values for BN254.
///
/// Example:
///
/// ```noir
/// assert_eq(std::field::modulus_num_bits(), 254);
/// ```
#[builtin(modulus_num_bits)]
pub comptime fn modulus_num_bits() -> u64 {}

/// Returns the bits of the field modulus, most significant first, without leading zeros.
///
/// This is a `comptime` function: the value is computed at compile time for the field being
/// compiled for. The example shows the values for BN254.
///
/// Example:
///
/// ```noir
/// let bits = std::field::modulus_be_bits();
/// assert_eq(bits.len(), 254);
/// assert(bits[0]);
/// ```
#[builtin(modulus_be_bits)]
pub comptime fn modulus_be_bits() -> [bool] {}

/// Returns the bits of the field modulus, least significant first, without leading zeros.
///
/// This is a `comptime` function: the value is computed at compile time for the field being
/// compiled for. The example shows the values for BN254.
///
/// Example:
///
/// ```noir
/// let bits = std::field::modulus_le_bits();
/// assert_eq(bits.len(), 254);
/// // The modulus is odd.
/// assert(bits[0]);
/// ```
#[builtin(modulus_le_bits)]
pub comptime fn modulus_le_bits() -> [bool] {}

/// Returns the bytes of the field modulus, most significant first.
///
/// This is a `comptime` function: the value is computed at compile time for the field being
/// compiled for. The example shows the values for BN254.
///
/// Example:
///
/// ```noir
/// let bytes = std::field::modulus_be_bytes();
/// assert_eq(bytes.len(), 32);
/// assert_eq(bytes[0], 0x30);
/// ```
#[builtin(modulus_be_bytes)]
pub comptime fn modulus_be_bytes() -> [u8] {}

/// Returns the bytes of the field modulus, least significant first.
///
/// This is a `comptime` function: the value is computed at compile time for the field being
/// compiled for. The example shows the values for BN254.
///
/// Example:
///
/// ```noir
/// let bytes = std::field::modulus_le_bytes();
/// assert_eq(bytes.len(), 32);
/// assert_eq(bytes[0], 0x01);
/// ```
#[builtin(modulus_le_bytes)]
pub comptime fn modulus_le_bytes() -> [u8] {}

/// An unconstrained only built in to efficiently compare fields.
#[builtin(field_less_than)]
unconstrained fn __field_less_than(x: Field, y: Field) -> bool {}

pub(crate) unconstrained fn field_less_than(x: Field, y: Field) -> bool {
    __field_less_than(x, y)
}

/// The bytes a field element decomposes into. `to_le_bytes` and `to_be_bytes` zero pad past them.
global MODULUS_BYTES: u32 = modulus_le_bytes().len();

/// The bits a field element decomposes into. `to_le_bits` and `to_be_bits` zero pad past them.
pub(crate) global MODULUS_BITS: u32 = modulus_num_bits() as u32;

// `Field::lt` reads a field element as `lo + ORDERING_RADIX * hi`, two limbs of half the
// modulus's bytes, rounded up.
global ORDERING_LIMB_BYTES: u32 = (MODULUS_BYTES + 1) / 2;
global ORDERING_LIMB_BITS: u32 = 8 * ORDERING_LIMB_BYTES;
global ORDERING_RADIX: Field = comptime { 256.pow_32(Field::from(ORDERING_LIMB_BYTES)) };
// The limbs of `p - 1`.
global MAX_ORDERING_LIMBS: (Field, Field) = comptime {
    let bytes: [u8; MODULUS_BYTES] = modulus_le_bytes().as_array();
    let (lo, hi) = split_ordering_bytes(bytes);
    // The modulus is odd, so subtracting one only affects the low limb.
    (lo - 1, hi)
};

fn split_ordering_bytes(bytes: [u8; MODULUS_BYTES]) -> (Field, Field) {
    let mut lo = 0;
    let mut hi = 0;
    for i in 0..ORDERING_LIMB_BYTES {
        lo = lo * 256 + Field::from(bytes[ORDERING_LIMB_BYTES - 1 - i]);
    }
    for i in 0..(MODULUS_BYTES - ORDERING_LIMB_BYTES) {
        hi = hi * 256 + Field::from(bytes[MODULUS_BYTES - 1 - i]);
    }
    (lo, hi)
}

unconstrained fn ordering_limbs_hint(x: Field) -> (Field, Field) {
    split_ordering_bytes(x.to_le_bytes())
}

fn ordering_limbs(x: Field) -> (Field, Field) {
    // Safety: `assert_ordering_limbs` checks the hint.
    let (lo, hi) = unsafe { ordering_limbs_hint(x) };
    assert_ordering_limbs(x, lo, hi);
    (lo, hi)
}

// Asserts that `lo` and `hi` are the limbs of `x` as an integer in `0..p`.
fn assert_ordering_limbs(x: Field, lo: Field, hi: Field) {
    lo.assert_max_bit_size::<ORDERING_LIMB_BITS>();
    hi.assert_max_bit_size::<ORDERING_LIMB_BITS>();
    assert(lo + ORDERING_RADIX * hi == x);

    let (max_lo, max_hi) = MAX_ORDERING_LIMBS;
    let borrow = subtract_ordering_limbs(max_lo, lo, 0);
    // The high limb must subtract without borrowing, so the decomposition is at most p - 1.
    (max_hi - hi - borrow as Field).assert_max_bit_size::<ORDERING_LIMB_BITS>();
}

fn subtract_ordering_limbs(x: Field, y: Field, incoming_borrow: Field) -> bool {
    // Safety: `assert_ordering_borrow` checks the hint.
    let borrow = unsafe { field_less_than(x, y + incoming_borrow) };
    assert_ordering_borrow(x, y, incoming_borrow, borrow);
    borrow
}

// For two limbs below ORDERING_RADIX and a bit of incoming borrow, exactly one outgoing
// borrow puts the difference in [0, ORDERING_RADIX). The field holds twice the radix.
fn assert_ordering_borrow(x: Field, y: Field, incoming_borrow: Field, borrow: bool) {
    static_assert(
        ORDERING_LIMB_BITS + 1 < MODULUS_BITS,
        "the field must hold twice the limb radix",
    );
    let borrow_bit = borrow as Field;
    borrow_bit.assert_max_bit_size::<1>();
    let difference = x - y - incoming_borrow + borrow_bit * ORDERING_RADIX;
    difference.assert_max_bit_size::<ORDERING_LIMB_BITS>();
}

mod tests {
    use crate::{convert::From, panic::panic, runtime};
    use super::{
        assert_ordering_borrow, assert_ordering_limbs, field_less_than, MAX_ORDERING_LIMBS,
        modulus_be_bits, modulus_be_bytes, MODULUS_BITS, MODULUS_BYTES, modulus_le_bits,
        modulus_le_bytes, ORDERING_RADIX,
    };

    #[test]
    // docs:start:to_be_bits_example
    fn test_to_be_bits() {
        let field = 2;
        let bits: [bool; 8] = field.to_be_bits();
        assert_eq(bits, [false, false, false, false, false, false, true, false]);
    }
    // docs:end:to_be_bits_example

    #[test]
    // docs:start:to_le_bits_example
    fn test_to_le_bits() {
        let field = 2;
        let bits: [bool; 8] = field.to_le_bits();
        assert_eq(bits, [false, true, false, false, false, false, false, false]);
    }
    // docs:end:to_le_bits_example

    #[test]
    // docs:start:to_be_bytes_example
    fn test_to_be_bytes() {
        let field = 2;
        let bytes: [u8; 8] = field.to_be_bytes();
        assert_eq(bytes, [0, 0, 0, 0, 0, 0, 0, 2]);
        assert_eq(Field::from_be_bytes::<8>(bytes), field);
    }
    // docs:end:to_be_bytes_example

    #[test]
    // docs:start:to_le_bytes_example
    fn test_to_le_bytes() {
        let field = 2;
        let bytes: [u8; 8] = field.to_le_bytes();
        assert_eq(bytes, [2, 0, 0, 0, 0, 0, 0, 0]);
        assert_eq(Field::from_le_bytes::<8>(bytes), field);
    }
    // docs:end:to_le_bytes_example

    #[test]
    // docs:start:to_be_radix_example
    fn test_to_be_radix() {
        // 259, in base 256, big endian, is [1, 3].
        // i.e. 3 * 256^0 + 1 * 256^1
        let field = 259;

        // The radix (in this example, 256) must be a power of 2.
        // The length of the returned byte array can be specified to be
        // >= the amount of space needed.
        let bytes: [u8; 8] = field.to_be_radix(256);
        assert_eq(bytes, [0, 0, 0, 0, 0, 0, 1, 3]);
        assert_eq(Field::from_be_bytes::<8>(bytes), field);
    }
    // docs:end:to_be_radix_example

    #[test]
    // docs:start:to_le_radix_example
    fn test_to_le_radix() {
        // 259, in base 256, little endian, is [3, 1].
        // i.e. 3 * 256^0 + 1 * 256^1
        let field = 259;

        // The radix (in this example, 256) must be a power of 2.
        // The length of the returned byte array can be specified to be
        // >= the amount of space needed.
        let bytes: [u8; 8] = field.to_le_radix(256);
        assert_eq(bytes, [3, 1, 0, 0, 0, 0, 0, 0]);
        assert_eq(Field::from_le_bytes::<8>(bytes), field);
    }
    // docs:end:to_le_radix_example

    #[test(should_fail_with = "radix must be greater than 1")]
    fn test_to_le_radix_1() {
        // this test should only fail in constrained mode
        if !runtime::is_unconstrained() {
            let field = 2;
            let _: [u8; 8] = field.to_le_radix(1);
        } else {
            panic("radix must be greater than 1");
        }
    }

    // Updated test to account for Brillig restriction that radix must be greater than 2
    #[test(should_fail_with = "radix must be greater than 1")]
    fn test_to_le_radix_brillig_1() {
        // this test should only fail in constrained mode
        if !runtime::is_unconstrained() {
            let field = 1;
            let _: [u8; 8] = field.to_le_radix(1);
        } else {
            panic("radix must be greater than 1");
        }
    }

    #[test(should_fail_with = "radix must be a power of 2")]
    fn test_to_le_radix_3() {
        // this test should only fail in constrained mode
        if !runtime::is_unconstrained() {
            let field = 2;
            let _: [u8; 8] = field.to_le_radix(3);
        } else {
            panic("radix must be a power of 2");
        }
    }

    #[test]
    fn test_to_le_radix_brillig_3() {
        // this test should only fail in constrained mode
        if runtime::is_unconstrained() {
            let field = 1;
            let out: [u8; 8] = field.to_le_radix(3);
            let mut expected = [0; 8];
            expected[0] = 1;
            assert(out == expected, "unexpected result");
        }
    }

    #[test(should_fail_with = "radix must be less than or equal to 256")]
    fn test_to_le_radix_512() {
        // this test should only fail in constrained mode
        if !runtime::is_unconstrained() {
            let field = 2;
            let _: [u8; 8] = field.to_le_radix(512);
        } else {
            panic("radix must be less than or equal to 256")
        }
    }

    #[test(should_fail_with = "Field failed to decompose into specified 4 limbs")]
    unconstrained fn not_enough_limbs_brillig() {
        // 2^32 takes five bytes.
        let _: [u8; 4] = 0x100000000.to_le_bytes();
    }

    #[test(should_fail_with = "Field failed to decompose into specified 4 limbs")]
    fn not_enough_limbs() {
        // 2^32 takes five bytes.
        let _: [u8; 4] = 0x100000000.to_le_bytes();
    }

    #[test(should_fail_with = "Field failed to decompose into specified 0 limbs")]
    unconstrained fn non_zero_field_to_le_bytes_zero_limbs() {
        let _: [u8; 0] = 5.to_le_bytes();
    }

    #[test(should_fail_with = "Field failed to decompose into specified 0 limbs")]
    unconstrained fn non_zero_field_to_be_bytes_zero_limbs() {
        let _: [u8; 0] = 5.to_be_bytes();
    }

    #[test]
    unconstrained fn zero_field_to_bytes_zero_limbs_unconstrained() {
        assert_eq((0 as Field).to_le_bytes::<0>().len(), 0);
        assert_eq((0 as Field).to_be_bytes::<0>().len(), 0);
        assert_eq((0 as Field).to_le_bits::<0>().len(), 0);
        assert_eq((0 as Field).to_be_bits::<0>().len(), 0);
    }

    #[test]
    fn zero_field_to_bytes_zero_limbs_constrained() {
        assert_eq((0 as Field).to_le_bytes::<0>().len(), 0);
        assert_eq((0 as Field).to_be_bytes::<0>().len(), 0);
        assert_eq((0 as Field).to_le_bits::<0>().len(), 0);
        assert_eq((0 as Field).to_be_bits::<0>().len(), 0);
    }

    #[test]
    fn zero_field_to_bytes_zero_limbs_comptime() {
        let _: [u8; 0] = comptime { (0 as Field).to_le_bytes() };
        let _: [u8; 0] = comptime { (0 as Field).to_be_bytes() };
        let _: [bool; 0] = comptime { (0 as Field).to_le_bits() };
        let _: [bool; 0] = comptime { (0 as Field).to_be_bits() };
    }

    fn assert_lt_agrees_with_the_canonical_order() {
        assert(Field::lt(0, 1));
        assert(!Field::lt(1, 0));
        assert(!Field::lt(0, 0));
        assert(!Field::lt(42, 42));
        assert(Field::lt(1, 0x100));
        assert(!Field::lt(0x100, 1));
        assert(Field::lt(0, -1));
        assert(Field::lt(0x100, -1));
        assert(!Field::lt(-1, 0));
        assert(Field::lt(-2, -1));
        assert(!Field::lt(-1, -2));
    }

    #[test]
    fn test_lt_agrees_with_the_canonical_order() {
        assert_lt_agrees_with_the_canonical_order();
    }

    // `Field::lt` takes a different branch outside a constrained context.
    #[test]
    unconstrained fn test_lt_agrees_with_the_canonical_order_unconstrained() {
        assert_lt_agrees_with_the_canonical_order();
    }

    fn assert_gt_agrees_with_the_canonical_order() {
        assert(Field::gt(1, 0));
        assert(!Field::gt(0, 1));
        assert(!Field::gt(0, 0));
        assert(!Field::gt(42, 42));
        assert(Field::gt(0x100, 1));
        assert(!Field::gt(1, 0x100));
        assert(Field::gt(-1, 0));
        assert(Field::gt(-1, 0x100));
        assert(!Field::gt(0, -1));
        assert(Field::gt(-1, -2));
        assert(!Field::gt(-2, -1));
    }

    #[test]
    fn test_gt_agrees_with_the_canonical_order() {
        assert_gt_agrees_with_the_canonical_order();
    }

    // `Field::gt` takes a different branch outside a constrained context.
    #[test]
    unconstrained fn test_gt_agrees_with_the_canonical_order_unconstrained() {
        assert_gt_agrees_with_the_canonical_order();
    }

    // The checks `Field::lt` puts on its hints, fed the values a dishonest prover could return.

    #[test]
    fn ordering_limbs_accept_the_limbs_of_p_minus_one() {
        let (max_lo, max_hi) = MAX_ORDERING_LIMBS;
        assert_ordering_limbs(-1, max_lo, max_hi);
    }

    // The limbs of `p` fit the limb width and recompose to `0`, so only the bound below `p`
    // rejects them.
    #[test(should_fail_with = "call to assert_max_bit_size")]
    fn ordering_limbs_reject_the_limbs_of_p_as_zero() {
        let (max_lo, max_hi) = MAX_ORDERING_LIMBS;
        assert_ordering_limbs(0, max_lo + 1, max_hi);
    }

    #[test(should_fail_with = "call to assert_max_bit_size")]
    fn ordering_limbs_reject_a_low_limb_past_its_width() {
        assert_ordering_limbs(ORDERING_RADIX, ORDERING_RADIX, 0);
    }

    // A high limb of `-1` recomposes and passes the bound, so only its range check rejects it.
    #[test(should_fail_with = "call to assert_max_bit_size")]
    fn ordering_limbs_reject_a_negative_high_limb() {
        assert_ordering_limbs(1 - ORDERING_RADIX, 1, -1);
    }

    #[test(should_fail)]
    fn ordering_limbs_reject_the_limbs_of_another_value() {
        assert_ordering_limbs(1, 0, 0);
    }

    #[test(should_fail_with = "call to assert_max_bit_size")]
    fn ordering_borrow_rejects_a_missing_borrow() {
        assert_ordering_borrow(1, 2, 0, false);
    }

    #[test(should_fail_with = "call to assert_max_bit_size")]
    fn ordering_borrow_rejects_a_spurious_borrow() {
        assert_ordering_borrow(2, 1, 0, true);
    }

    #[test]
    unconstrained fn test_field_less_than() {
        assert(field_less_than(0, 1));
        assert(field_less_than(0, 0x100));
        assert(field_less_than(0x100, 0 - 1));
        assert(!field_less_than(0 - 1, 0));
    }

    #[test]
    unconstrained fn test_large_field_values_unconstrained() {
        // 64 bits wide and below the modulus of every supported field.
        let large_field = 0xfffffffeffffffff;

        let bits: [bool; 64] = large_field.to_le_bits();
        assert_eq(bits[0], true);

        let bytes: [u8; 8] = large_field.to_le_bytes();
        assert_eq(Field::from_le_bytes::<8>(bytes), large_field);

        let radix_bytes: [u8; 8] = large_field.to_le_radix(256);
        assert_eq(Field::from_le_bytes::<8>(radix_bytes), large_field);
    }

    #[test]
    fn test_large_field_values() {
        // 64 bits wide and below the modulus of every supported field.
        let large_val = 0xfffffffeffffffff;

        let bits: [bool; 64] = large_val.to_le_bits();
        assert_eq(bits[0], true);

        let bytes: [u8; 8] = large_val.to_le_bytes();
        assert_eq(Field::from_le_bytes::<8>(bytes), large_val);

        let radix_bytes: [u8; 8] = large_val.to_le_radix(256);
        assert_eq(Field::from_le_bytes::<8>(radix_bytes), large_val);
    }

    #[test]
    fn test_decomposition_edge_cases() {
        let zero_bits: [bool; 8] = 0.to_le_bits();
        assert_eq(zero_bits, [false; 8]);

        let zero_bytes: [u8; 8] = 0.to_le_bytes();
        assert_eq(zero_bytes, [0; 8]);

        let one_bits: [bool; 8] = 1.to_le_bits();
        let expected: [bool; 8] = [true, false, false, false, false, false, false, false];
        assert_eq(one_bits, expected);

        let pow2_bits: [bool; 8] = 4.to_le_bits();
        let expected: [bool; 8] = [false, false, true, false, false, false, false, false];
        assert_eq(pow2_bits, expected);
    }

    #[test]
    fn test_pow_32() {
        assert_eq(2.pow_32(3), 8);
        assert_eq(3.pow_32(2), 9);
        assert_eq(5.pow_32(0), 1);
        assert_eq(7.pow_32(1), 7);

        assert_eq(2.pow_32(10), 1024);

        assert_eq(0.pow_32(5), 0);
        assert_eq(0.pow_32(0), 1);

        assert_eq(1.pow_32(100), 1);
    }

    #[test]
    fn test_sgn0() {
        assert_eq(0.sgn0(), false);
        assert_eq(2.sgn0(), false);
        assert_eq(4.sgn0(), false);
        assert_eq(100.sgn0(), false);

        assert_eq(1.sgn0(), true);
        assert_eq(3.sgn0(), true);
        assert_eq(5.sgn0(), true);
        assert_eq(101.sgn0(), true);
    }

    #[test(should_fail_with = "Field failed to decompose into specified 8 limbs")]
    fn test_bit_decomposition_overflow() {
        // 8 bits can't represent large field values
        let large_val = 0x1000000000000000;
        let _: [bool; 8] = large_val.to_le_bits();
    }

    #[test(should_fail_with = "Field failed to decompose into specified 4 limbs")]
    fn test_byte_decomposition_overflow() {
        // 4 bytes can't represent large field values
        let large_val = 0x1000000000000000;
        let _: [u8; 4] = large_val.to_le_bytes();
    }

    #[test]
    fn test_to_from_be_bytes_edge_cases() {
        // checking that decrementing this byte produces the expected BE bytes for (modulus - 1)
        let mut p_minus_1_bytes: [u8; MODULUS_BYTES] = modulus_be_bytes().as_array();
        assert(p_minus_1_bytes[MODULUS_BYTES - 1] > 0);
        p_minus_1_bytes[MODULUS_BYTES - 1] -= 1;

        let p_minus_1 = Field::from_be_bytes::<MODULUS_BYTES>(p_minus_1_bytes);
        assert_eq(p_minus_1 + 1, 0);

        // checking that converting (modulus - 1) from and then to BE bytes produces the same bytes
        let p_minus_1_converted_bytes: [u8; MODULUS_BYTES] = p_minus_1.to_be_bytes();
        assert_eq(p_minus_1_converted_bytes, p_minus_1_bytes);

        // checking that incrementing this byte produces BE bytes for (modulus + 1)
        let mut p_plus_1_bytes: [u8; MODULUS_BYTES] = modulus_be_bytes().as_array();
        assert(p_plus_1_bytes[MODULUS_BYTES - 1] < 255);
        p_plus_1_bytes[MODULUS_BYTES - 1] += 1;

        let p_plus_1 = Field::from_be_bytes::<MODULUS_BYTES>(p_plus_1_bytes);
        assert_eq(p_plus_1, 1);

        // checking that converting p_plus_1 to BE bytes produces the same
        // byte set to 1 as p_plus_1_bytes and otherwise zeroes
        let mut p_plus_1_converted_bytes: [u8; MODULUS_BYTES] = p_plus_1.to_be_bytes();
        assert_eq(p_plus_1_converted_bytes[MODULUS_BYTES - 1], 1);
        p_plus_1_converted_bytes[MODULUS_BYTES - 1] = 0;
        assert_eq(p_plus_1_converted_bytes, [0; MODULUS_BYTES]);

        // checking that Field::from_be_bytes::<MODULUS_BYTES> on the Field modulus produces 0
        let p = Field::from_be_bytes::<MODULUS_BYTES>(modulus_be_bytes().as_array());
        assert_eq(p, 0);

        // checking that converting 0 to BE bytes produces zeroes
        let p_bytes: [u8; MODULUS_BYTES] = 0.to_be_bytes();
        assert_eq(p_bytes, [0; MODULUS_BYTES]);
    }

    #[test]
    fn test_to_from_le_bytes_edge_cases() {
        // checking that decrementing this byte produces the expected LE bytes for (modulus - 1)
        let mut p_minus_1_bytes: [u8; MODULUS_BYTES] = modulus_le_bytes().as_array();
        assert(p_minus_1_bytes[0] > 0);
        p_minus_1_bytes[0] -= 1;

        let p_minus_1 = Field::from_le_bytes::<MODULUS_BYTES>(p_minus_1_bytes);
        assert_eq(p_minus_1 + 1, 0);

        // checking that converting (modulus - 1) from and then to BE bytes produces the same bytes
        let p_minus_1_converted_bytes: [u8; MODULUS_BYTES] = p_minus_1.to_le_bytes();
        assert_eq(p_minus_1_converted_bytes, p_minus_1_bytes);

        // checking that incrementing this byte produces LE bytes for (modulus + 1)
        let mut p_plus_1_bytes: [u8; MODULUS_BYTES] = modulus_le_bytes().as_array();
        assert(p_plus_1_bytes[0] < 255);
        p_plus_1_bytes[0] += 1;

        let p_plus_1 = Field::from_le_bytes::<MODULUS_BYTES>(p_plus_1_bytes);
        assert_eq(p_plus_1, 1);

        // checking that converting p_plus_1 to LE bytes produces the same
        // byte set to 1 as p_plus_1_bytes and otherwise zeroes
        let mut p_plus_1_converted_bytes: [u8; MODULUS_BYTES] = p_plus_1.to_le_bytes();
        assert_eq(p_plus_1_converted_bytes[0], 1);
        p_plus_1_converted_bytes[0] = 0;
        assert_eq(p_plus_1_converted_bytes, [0; MODULUS_BYTES]);

        // checking that Field::from_le_bytes::<MODULUS_BYTES> on the Field modulus produces 0
        let p = Field::from_le_bytes::<MODULUS_BYTES>(modulus_le_bytes().as_array());
        assert_eq(p, 0);

        // checking that converting 0 to LE bytes produces zeroes
        let p_bytes: [u8; MODULUS_BYTES] = 0.to_le_bytes();
        assert_eq(p_bytes, [0; MODULUS_BYTES]);
    }

    #[test]
    fn test_from_le_bytes_checked_accepts_modulus_minus_one() {
        let mut p_minus_1_bytes: [u8; MODULUS_BYTES] = modulus_le_bytes().as_array();
        assert(p_minus_1_bytes[0] > 0);
        p_minus_1_bytes[0] -= 1;
        let p_minus_1 = Field::from_le_bytes_checked::<MODULUS_BYTES>(p_minus_1_bytes);
        assert_eq(p_minus_1 + 1, 0);
    }

    #[test(should_fail_with = "input bytes are not a canonical field representation")]
    fn test_from_le_bytes_checked_rejects_modulus() {
        let _ = Field::from_le_bytes_checked::<MODULUS_BYTES>(modulus_le_bytes().as_array());
    }

    #[test(should_fail_with = "input bytes are not a canonical field representation")]
    fn test_from_le_bytes_checked_rejects_modulus_plus_one() {
        let mut p_plus_1_bytes: [u8; MODULUS_BYTES] = modulus_le_bytes().as_array();
        assert(p_plus_1_bytes[0] < 255);
        p_plus_1_bytes[0] += 1;
        let _ = Field::from_le_bytes_checked::<MODULUS_BYTES>(p_plus_1_bytes);
    }

    #[test]
    fn test_from_be_bytes_checked_accepts_modulus_minus_one() {
        let mut p_minus_1_bytes: [u8; MODULUS_BYTES] = modulus_be_bytes().as_array();
        assert(p_minus_1_bytes[MODULUS_BYTES - 1] > 0);
        p_minus_1_bytes[MODULUS_BYTES - 1] -= 1;
        let p_minus_1 = Field::from_be_bytes_checked::<MODULUS_BYTES>(p_minus_1_bytes);
        assert_eq(p_minus_1 + 1, 0);
    }

    #[test(should_fail_with = "input bytes are not a canonical field representation")]
    fn test_from_be_bytes_checked_rejects_modulus() {
        let _ = Field::from_be_bytes_checked::<MODULUS_BYTES>(modulus_be_bytes().as_array());
    }

    #[test(should_fail_with = "input bytes are not a canonical field representation")]
    fn test_from_be_bytes_checked_rejects_modulus_plus_one() {
        let mut p_plus_1_bytes: [u8; MODULUS_BYTES] = modulus_be_bytes().as_array();
        assert(p_plus_1_bytes[MODULUS_BYTES - 1] < 255);
        p_plus_1_bytes[MODULUS_BYTES - 1] += 1;
        let _ = Field::from_be_bytes_checked::<MODULUS_BYTES>(p_plus_1_bytes);
    }

    #[test]
    fn test_from_bytes_checked_small_n() {
        // For N < modulus_bytes().len(), the input cannot overflow the modulus, so the checked
        // variants behave identically to the unchecked ones.
        let le_bytes: [u8; 8] = [3, 1, 0, 0, 0, 0, 0, 0];
        assert_eq(Field::from_le_bytes_checked::<8>(le_bytes), 259);
        let be_bytes: [u8; 8] = [0, 0, 0, 0, 0, 0, 1, 3];
        assert_eq(Field::from_be_bytes_checked::<8>(be_bytes), 259);
    }

    // Sizes past the modulus's own.
    global WIDE_BYTES: u32 = MODULUS_BYTES + 8;
    global WIDE_BITS: u32 = MODULUS_BITS + 8;

    fn assert_decompositions_past_the_modulus_are_zero_padded() {
        // `-1` leaves no byte and no bit of the modulus's own unused.
        let p_minus_1: Field = -1;

        let own_bytes: [u8; MODULUS_BYTES] = p_minus_1.to_le_bytes();
        let le_bytes: [u8; WIDE_BYTES] = p_minus_1.to_le_bytes();
        let be_bytes: [u8; WIDE_BYTES] = p_minus_1.to_be_bytes();
        for i in 0..WIDE_BYTES {
            let expected = if i < MODULUS_BYTES { own_bytes[i] } else { 0 };
            assert_eq(le_bytes[i], expected);
            assert_eq(be_bytes[WIDE_BYTES - 1 - i], expected);
        }

        let own_bits: [bool; MODULUS_BITS] = p_minus_1.to_le_bits();
        let le_bits: [bool; WIDE_BITS] = p_minus_1.to_le_bits();
        let be_bits: [bool; WIDE_BITS] = p_minus_1.to_be_bits();
        for i in 0..WIDE_BITS {
            let expected = if i < MODULUS_BITS { own_bits[i] } else { false };
            assert_eq(le_bits[i], expected);
            assert_eq(be_bits[WIDE_BITS - 1 - i], expected);
        }
    }

    #[test]
    fn test_decompositions_past_the_modulus_are_zero_padded() {
        assert_decompositions_past_the_modulus_are_zero_padded();
    }

    // The decompositions take a different branch outside a constrained context.
    #[test]
    unconstrained fn test_decompositions_past_the_modulus_are_zero_padded_unconstrained() {
        assert_decompositions_past_the_modulus_are_zero_padded();
    }

    /// The bytes of `-1` in `WIDE_BYTES` little endian bytes.
    fn wide_p_minus_1_le_bytes() -> [u8; WIDE_BYTES] {
        let own_bytes: [u8; MODULUS_BYTES] = (-1).to_le_bytes();
        let mut bytes = [0; WIDE_BYTES];
        for i in 0..MODULUS_BYTES {
            bytes[i] = own_bytes[i];
        }
        bytes
    }

    fn reversed(bytes: [u8; WIDE_BYTES]) -> [u8; WIDE_BYTES] {
        let mut reversed = [0; WIDE_BYTES];
        for i in 0..WIDE_BYTES {
            reversed[i] = bytes[WIDE_BYTES - 1 - i];
        }
        reversed
    }

    #[test]
    fn test_from_bytes_past_the_modulus() {
        let le_bytes = wide_p_minus_1_le_bytes();
        assert_eq(Field::from_le_bytes::<WIDE_BYTES>(le_bytes), -1);
        assert_eq(Field::from_be_bytes::<WIDE_BYTES>(reversed(le_bytes)), -1);
        assert_eq(Field::from_le_bytes_checked::<WIDE_BYTES>(le_bytes), -1);
        assert_eq(Field::from_be_bytes_checked::<WIDE_BYTES>(reversed(le_bytes)), -1);

        // A byte past the modulus's own wraps around.
        let mut one_past = [0; WIDE_BYTES];
        one_past[MODULUS_BYTES] = 1;
        let wrapped = 256.pow_32(Field::from(MODULUS_BYTES));
        assert_eq(Field::from_le_bytes::<WIDE_BYTES>(one_past), wrapped);
        assert_eq(Field::from_be_bytes::<WIDE_BYTES>(reversed(one_past)), wrapped);
    }

    #[test(should_fail_with = "input bytes are not a canonical field representation")]
    fn test_from_le_bytes_checked_rejects_a_byte_past_the_modulus() {
        let mut bytes = [0; WIDE_BYTES];
        bytes[MODULUS_BYTES] = 1;
        let _ = Field::from_le_bytes_checked::<WIDE_BYTES>(bytes);
    }

    #[test(should_fail_with = "input bytes are not a canonical field representation")]
    fn test_from_be_bytes_checked_rejects_a_byte_past_the_modulus() {
        let mut bytes = [0; WIDE_BYTES];
        bytes[WIDE_BYTES - 1 - MODULUS_BYTES] = 1;
        let _ = Field::from_be_bytes_checked::<WIDE_BYTES>(bytes);
    }

    /// Convert a little endian bit array to a field element.
    /// If the provided bit array overflows the field modulus then the Field will silently wrap around.
    fn from_le_bits<let N: u32>(bits: [bool; N]) -> Field {
        let mut v = 1;
        let mut result = 0;

        for i in 0..N {
            result += (bits[i] as Field) * v;
            v = v * 2;
        }
        result
    }

    /// Convert a big endian bit array to a field element.
    /// If the provided bit array overflows the field modulus then the Field will silently wrap around.
    fn from_be_bits<let N: u32>(bits: [bool; N]) -> Field {
        let mut v = 1;
        let mut result = 0;

        for i in 0..N {
            result += (bits[N - 1 - i] as Field) * v;
            v = v * 2;
        }
        result
    }

    #[test]
    fn test_to_from_be_bits_edge_cases() {
        // checking that decrementing this bit produces the expected BE bits for (modulus - 1)
        let mut p_minus_1_bits: [bool; MODULUS_BITS] = modulus_be_bits().as_array();
        assert(p_minus_1_bits[MODULUS_BITS - 1]);
        p_minus_1_bits[MODULUS_BITS - 1] = false;

        let p_minus_1 = from_be_bits::<MODULUS_BITS>(p_minus_1_bits);
        assert_eq(p_minus_1 + 1, 0);

        // checking that converting (modulus - 1) from and then to BE bits produces the same bits
        let p_minus_1_converted_bits: [bool; MODULUS_BITS] = p_minus_1.to_be_bits();
        assert_eq(p_minus_1_converted_bits, p_minus_1_bits);

        // checking that incrementing this bit produces BE bits for (modulus + 4)
        let mut p_plus_4_bits: [bool; MODULUS_BITS] = modulus_be_bits().as_array();
        assert(!p_plus_4_bits[MODULUS_BITS - 3]);
        p_plus_4_bits[MODULUS_BITS - 3] = true;

        let p_plus_4 = from_be_bits::<MODULUS_BITS>(p_plus_4_bits);
        assert_eq(p_plus_4, 4);

        // checking that converting p_plus_4 to BE bits produces the same
        // bit set to 1 as p_plus_4_bits and otherwise zeroes
        let mut p_plus_4_converted_bits: [bool; MODULUS_BITS] = p_plus_4.to_be_bits();
        assert(p_plus_4_converted_bits[MODULUS_BITS - 3]);
        p_plus_4_converted_bits[MODULUS_BITS - 3] = false;
        assert_eq(p_plus_4_converted_bits, [false; MODULUS_BITS]);

        // checking that Field::from_be_bits::<MODULUS_BITS> on the Field modulus produces 0
        let p = from_be_bits::<MODULUS_BITS>(modulus_be_bits().as_array());
        assert_eq(p, 0);

        // checking that converting 0 to BE bits produces false values
        let p_bits: [bool; MODULUS_BITS] = 0.to_be_bits();
        assert_eq(p_bits, [false; MODULUS_BITS]);
    }

    #[test]
    fn test_to_from_le_bits_edge_cases() {
        // checking that decrementing this bit produces the expected LE bits for (modulus - 1)
        let mut p_minus_1_bits: [bool; MODULUS_BITS] = modulus_le_bits().as_array();
        assert(p_minus_1_bits[0]);
        p_minus_1_bits[0] = false;

        let p_minus_1 = from_le_bits::<MODULUS_BITS>(p_minus_1_bits);
        assert_eq(p_minus_1 + 1, 0);

        // checking that converting (modulus - 1) from and then to BE bits produces the same bits
        let p_minus_1_converted_bits: [bool; MODULUS_BITS] = p_minus_1.to_le_bits();
        assert_eq(p_minus_1_converted_bits, p_minus_1_bits);

        // checking that incrementing this bit produces LE bits for (modulus + 4)
        let mut p_plus_4_bits: [bool; MODULUS_BITS] = modulus_le_bits().as_array();
        assert(!p_plus_4_bits[2]);
        p_plus_4_bits[2] = true;

        let p_plus_4 = from_le_bits::<MODULUS_BITS>(p_plus_4_bits);
        assert_eq(p_plus_4, 4);

        // checking that converting p_plus_4 to LE bits produces the same
        // bit set to 1 as p_plus_4_bits and otherwise zeroes
        let mut p_plus_4_converted_bits: [bool; MODULUS_BITS] = p_plus_4.to_le_bits();
        assert(p_plus_4_converted_bits[2]);
        p_plus_4_converted_bits[2] = false;
        assert_eq(p_plus_4_converted_bits, [false; MODULUS_BITS]);

        // checking that Field::from_le_bits::<MODULUS_BITS> on the Field modulus produces 0
        let p = from_le_bits::<MODULUS_BITS>(modulus_le_bits().as_array());
        assert_eq(p, 0);

        // checking that converting 0 to LE bits produces false values
        let p_bits: [bool; MODULUS_BITS] = 0.to_le_bits();
        assert_eq(p_bits, [false; MODULUS_BITS]);
    }

    #[test(should_fail_with = "call to assert_max_bit_size")]
    fn max_bit_size_too_large() {
        let x: Field = 0x010000;
        x.assert_max_bit_size::<16>();
    }

}
