//@ codegen-matrix: standard
//@ run-call: popFullWordAliased() => true
//@ run-call: popPackedAliased() => true
//@ run-call: popNormal() => 1, 42, 0
//@ run-call-fail: popEmpty() => Panic(0x31)

// Storage array `.pop()` clears the popped element before updating the array
// length slot, matching solc. When assembly-forged storage sets the length so
// the popped element slot aliases the length slot itself
// (`keccak256(slot) + offset == slot (mod 2^256)`), writing the decremented
// length second preserves it instead of clearing or masking it.

contract C {
    uint256[] words;
    uint128[] packed;

    function popFullWordAliased() external returns (bool) {
        uint256 expected;
        assembly {
            mstore(0, words.slot)
            expected := sub(words.slot, keccak256(0, 32))
            sstore(words.slot, add(expected, 1))
        }
        words.pop();
        return words.length == expected;
    }

    function popPackedAliased() external returns (bool) {
        // `keccak256(1) >= 2^255`, so `offset = (1 - keccak256(1)) mod 2^256 < 2^255`
        // and `last = offset * 2` fits in `uint256` with `keccak256(1) + last / 2 == 1 (mod 2^256)`.
        uint256 expected;
        assembly {
            mstore(0, packed.slot)
            expected := shl(1, sub(packed.slot, keccak256(0, 32)))
            sstore(packed.slot, add(expected, 1))
        }
        packed.pop();
        return packed.length == expected;
    }

    function popNormal() external returns (uint256 len, uint256 first, uint256 cleared) {
        words.push(42);
        words.push(99);
        words.pop();
        len = words.length;
        first = words[0];
        assembly {
            mstore(0, words.slot)
            cleared := sload(add(keccak256(0, 32), 1))
        }
    }

    function popEmpty() external {
        words.pop();
    }
}
