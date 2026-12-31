// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {Test} from "forge-std/Test.sol";
import {VulnerableAuction} from "../src/VulnerableAuction.sol";
import {SecureAuction} from "../src/SecureAuction.sol";

contract FrontRunningTest is Test {
    address constant ALICE = address(101);
    address constant BOB = address(102);
    SecureAuction auction;

    function setUp() public {
        auction = new SecureAuction(1 hours, 1 hours);
        vm.deal(ALICE, 100 ether);
        vm.deal(BOB, 100 ether);
    }

    function testBefore_FirstEqualOfferWins() public {
        VulnerableAuction model = new VulnerableAuction();
        uint256 initial = vm.snapshotState();
        vm.prank(ALICE);
        model.bid(5);
        vm.prank(BOB);
        model.bid(5);
        assertEq(model.highestBidder(), ALICE);
        assertTrue(vm.revertToState(initial));
        vm.prank(BOB);
        model.bid(5);
        vm.prank(ALICE);
        model.bid(5);
        assertEq(model.highestBidder(), BOB);
    }

    function testAfter_BothRevealOrdersGiveSameWinner() public {
        commit(ALICE, 5 ether, "a");
        commit(BOB, 5 ether, "b");
        vm.warp(auction.commitDeadline());
        uint256 initial = vm.snapshotState();
        reveal(ALICE, 5 ether, "a");
        vm.expectRevert("Bid too low");
        reveal(BOB, 5 ether, "b");
        assertEq(auction.highestBidder(), ALICE);
        assertTrue(vm.revertToState(initial));
        reveal(BOB, 5 ether, "b");
        reveal(ALICE, 5 ether, "a");
        assertEq(auction.highestBidder(), ALICE);
    }

    function commit(address who, uint256 amount, bytes32 salt) private {
        bytes32 digest = auction.computeCommitment(who, amount, salt);
        vm.prank(who);
        auction.commitBid(digest);
    }

    function reveal(address who, uint256 amount, bytes32 salt) private {
        vm.prank(who);
        auction.revealBid{value: amount}(amount, salt);
    }

    function testAfter_ReverseRevealKeepsFirstCommitAndRefundsBob() public {
        commit(ALICE, 5 ether, "a");
        commit(BOB, 5 ether, "b");
        vm.warp(auction.commitDeadline());
        reveal(BOB, 5 ether, "b");
        reveal(ALICE, 5 ether, "a");
        assertEq(auction.highestBidder(), ALICE);
        assertEq(auction.pendingReturns(BOB), 5 ether);
        vm.prank(BOB);
        auction.withdrawRefund();
        assertEq(BOB.balance, 100 ether);
        vm.warp(auction.revealDeadline());
        auction.closeAuction();
        assertEq(auction.pendingReturns(address(this)), 5 ether);
    }

    function testPhaseBoundaries() public {
        commit(ALICE, 1 ether, "a");
        vm.expectRevert("Commit phase active");
        reveal(ALICE, 1 ether, "a");
        vm.warp(auction.commitDeadline());
        vm.expectRevert("Commit phase ended");
        auction.commitBid("late");
        vm.warp(auction.revealDeadline());
        vm.expectRevert("Reveal phase ended");
        reveal(ALICE, 1 ether, "a");
    }

    function testCommitmentRequiresCorrectSecretAndPayment() public {
        commit(ALICE, 1 ether, "a");
        vm.warp(auction.commitDeadline());
        vm.expectRevert("Invalid commitment");
        reveal(ALICE, 1 ether, "b");
        vm.prank(ALICE);
        vm.expectRevert("Wrong payment");
        auction.revealBid(1 ether, "a");
        reveal(ALICE, 1 ether, "a");
    }

    function testEmptyCommitmentRejected() public {
        vm.expectRevert("Empty commitment");
        auction.commitBid(0);
    }

    function testFuzz_WinnerAndAccounting(uint96 x, uint96 y, bool bobFirst) public {
        uint256 a = bound(x, 1, 100 ether);
        uint256 b = bound(y, 1, 100 ether);
        commit(ALICE, a, "a");
        commit(BOB, b, "b");
        vm.warp(auction.commitDeadline());
        if (bobFirst) {
            reveal(BOB, b, "b");
            if (a < b) vm.expectRevert("Bid too low");
            reveal(ALICE, a, "a");
        } else {
            reveal(ALICE, a, "a");
            if (b <= a) vm.expectRevert("Bid too low");
            reveal(BOB, b, "b");
        }
        assertEq(auction.highestBidder(), a >= b ? ALICE : BOB);
        assertEq(auction.highestBid(), a >= b ? a : b);
        assertEq(
            address(auction).balance, auction.highestBid() + auction.pendingReturns(ALICE) + auction.pendingReturns(BOB)
        );
    }
}
