// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../src/ReentrancyLock.sol";

contract AttackerContract {
    uint256 private constant ATTACK_COUNT = 2;
    uint256 private attackCounter;
    ReentrancyLock private target;

    receive() external payable {
        if (attackCounter < ATTACK_COUNT) {
            attackCounter++;
            target.claimGift();
        }
    }

    function attack(address _target) external payable {
        target = ReentrancyLock(_target);
        attackCounter = 0;
        target.claimGift();
    }
}

contract ReentrancyLockTest is Test {
    ReentrancyLock public lock;
    AttackerContract public attacker;
    address user = makeAddr("user");

    function setUp() public {
        lock = new ReentrancyLock();
        attacker = new AttackerContract();
        // Deploy contract with 2 ETH
        vm.deal(address(lock), 2 ether);
    }

    function testNormalClaim() public {
        vm.deal(user, 0.1 ether);

        vm.startPrank(user);
        uint256 balanceBefore = user.balance;
        lock.claimGift();
        uint256 balanceAfter = user.balance;
        vm.stopPrank();

        assertEq(balanceAfter - balanceBefore, 1 ether);
    }

    function testReentrancyAttack() public {
        uint256 initialBalance = address(lock).balance;

        vm.expectRevert();
        attacker.attack{value: 0.1 ether}(address(lock));

        assertEq(address(lock).balance, initialBalance);
    }

    function testCannotClaimTwice() public {
        vm.startPrank(user);

        lock.claimGift();

        vm.expectRevert();
        lock.claimGift();

        vm.stopPrank();
    }
}
