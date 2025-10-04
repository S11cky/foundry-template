// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../src/MyTokenPermit.sol";

contract MyTokenPermitTest is Test {
    MyTokenPermit token;

    // testovací kľúč a adresy
    uint256 ownerPk;
    address owner;
    address spender = address(0xBEEF);

    // EIP-2612 typehash pre permit
    bytes32 constant PERMIT_TYPEHASH =
        keccak256("Permit(address owner,address spender,uint256 value,uint256 nonce,uint256 deadline)");

    function setUp() public {
        token = new MyTokenPermit();

        // vytvoríme si "externého" vlastníka s priv. kľúčom
        ownerPk = 0xA11CE;
        owner = vm.addr(ownerPk);

        // po deployi drží supply kontraktu volajúci (address(this)),
        // nechceme presúvať tokeny – na permit to netreba,
        // ide iba o nastavenie allowance podpisom.
    }

    function _digest(
        address _owner,
        address _spender,
        uint256 _value,
        uint256 _nonce,
        uint256 _deadline
    ) internal view returns (bytes32) {
        bytes32 structHash = keccak256(
            abi.encode(
                PERMIT_TYPEHASH,
                _owner,
                _spender,
                _value,
                _nonce,
                _deadline
            )
        );
        return keccak256(abi.encodePacked("\x19\x01", token.DOMAIN_SEPARATOR(), structHash));
    }

    function testPermitSetsAllowance() public {
        uint256 value = 123 ether;
        uint256 deadline = block.timestamp + 1 hours;
        uint256 nonce = token.nonces(owner);

        bytes32 digest = _digest(owner, spender, value, nonce, deadline);
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(ownerPk, digest);

        // voláme permit – žiadny gas z ownera, len podpis
        token.permit(owner, spender, value, deadline, v, r, s);

        assertEq(token.allowance(owner, spender), value, "allowance not set");
        assertEq(token.nonces(owner), nonce + 1, "nonce not incremented");
    }

    function testPermitReplayFails() public {
        uint256 value = 1 ether;
        uint256 deadline = block.timestamp + 1 hours;

        bytes32 digest = _digest(owner, spender, value, token.nonces(owner), deadline);
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(ownerPk, digest);

        token.permit(owner, spender, value, deadline, v, r, s);
        // opätovný pokus s rovnakou (už použitou) signatúrou -> revert
        vm.expectRevert(); // nechytáme konkrétnu hlášku, stačí generic
        token.permit(owner, spender, value, deadline, v, r, s);
    }
}
