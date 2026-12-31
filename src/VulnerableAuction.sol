// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

/// @notice Laboratoire local en points fictifs. À égalité, la première offre gagne.
contract VulnerableAuction {
    address public highestBidder;
    uint256 public highestBid;
    event Offer(address indexed bidder, uint256 points);

    function bid(uint256 points) external {
        require(points > 0, "Empty bid");
        if (points > highestBid) {
            highestBid = points;
            highestBidder = msg.sender;
        }
        emit Offer(msg.sender, points);
    }
}
