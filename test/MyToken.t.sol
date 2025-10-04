// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../src/MyToken.sol";

contract MyTokenTest is Test {
    MyToken token;
    address alice = address(0xA11CE);

    function setUp() public {
        token = new MyToken();
    }

    // opravené: view – táto funkcia nemení stav
    function testInitialSupplyToOwner() public view {
        assertEq(token.totalSupply(), 1_000_000 ether);
        assertEq(token.balanceOf(address(this)), 1_000_000 ether);
    }

    function testOnlyOwnerCanMint() public {
        vm.prank(alice);
        vm.expectRevert(); // not owner
        token.mint(alice, 1 ether);

        token.mint(alice, 2 ether);
        assertEq(token.balanceOf(alice), 2 ether);
    }
}


