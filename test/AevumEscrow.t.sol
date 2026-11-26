// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {AevumEscrow} from "../contracts/AevumEscrow.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

/// @notice Minimal ERC-20 mock (6 decimals like tUSD8) for local tests only.
contract MockToken {
    string public name = "Mock tUSD8";
    string public symbol = "tUSD8";
    uint8 public decimals = 6;
    uint256 public totalSupply;
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    function mint(address to, uint256 amount) external {
        balanceOf[to] += amount;
        totalSupply += amount;
        emit Transfer(address(0), to, amount);
    }

    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        emit Approval(msg.sender, spender, amount);
        return true;
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        require(balanceOf[msg.sender] >= amount, "insufficient");
        balanceOf[msg.sender] -= amount;
        balanceOf[to] += amount;
        emit Transfer(msg.sender, to, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        require(balanceOf[from] >= amount, "insufficient");
        require(allowance[from][msg.sender] >= amount, "allowance");
        allowance[from][msg.sender] -= amount;
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        emit Transfer(from, to, amount);
        return true;
    }
}

contract AevumEscrowTest is Test {
    AevumEscrow public escrow;
    MockToken public token;

    address public payer = makeAddr("payer");
    address public payee = makeAddr("payee");
    address public stranger = makeAddr("stranger");

    uint256 public constant AMOUNT = 100_000_000; // 100 tUSD8 (6 decimals)
    uint256 public constant DEADLINE = 7 days;

    event EscrowCreated(
        uint256 indexed id,
        address indexed payer,
        address indexed payee,
        uint256 amount,
        uint256 deadline,
        string memo
    );
    event Delivered(uint256 indexed id);
    event Released(uint256 indexed id, uint256 amount);
    event Refunded(uint256 indexed id, uint256 amount);

    function setUp() public {
        token = new MockToken();
        escrow = new AevumEscrow(address(token));
        token.mint(payer, 1_000_000_000); // 1,000 tUSD8 to payer
        vm.prank(payer);
        token.approve(address(escrow), type(uint256).max);
    }

    function _create() internal returns (uint256 id) {
        vm.prank(payer);
        id = escrow.createEscrow(payee, AMOUNT, block.timestamp + DEADLINE, "invoice #1");
    }

    // --- happy path ---

    function testCreateEscrowHappyPath() public {
        vm.expectEmit(true, true, true, true);
        emit EscrowCreated(0, payer, payee, AMOUNT, block.timestamp + DEADLINE, "invoice #1");
        vm.prank(payer);
        uint256 id = escrow.createEscrow(payee, AMOUNT, block.timestamp + DEADLINE, "invoice #1");

        assertEq(id, 0);
        AevumEscrow.Escrow memory e = escrow.getEscrow(0);
        assertEq(e.payer, payer);
        assertEq(e.payee, payee);
        assertEq(e.token, address(token));
        assertEq(e.amount, AMOUNT);
        assertEq(e.deadline, block.timestamp + DEADLINE);
        assertEq(e.memo, "invoice #1");
        assertEq(uint256(e.state), uint256(AevumEscrow.State.FUNDED));
        assertEq(token.balanceOf(address(escrow)), AMOUNT);
        assertEq(token.balanceOf(payer), 1_000_000_000 - AMOUNT);
    }

    function testFullFlowCreateDeliverRelease() public {
        uint256 id = _create();

        vm.prank(payee);
        escrow.markDelivered(id);
        assertEq(uint256(escrow.getEscrow(id).state), uint256(AevumEscrow.State.DELIVERED));

        uint256 payeeBefore = token.balanceOf(payee);
        vm.prank(payer);
        escrow.release(id);
        assertEq(uint256(escrow.getEscrow(id).state), uint256(AevumEscrow.State.RELEASED));
        assertEq(token.balanceOf(payee), payeeBefore + AMOUNT);
        assertEq(token.balanceOf(address(escrow)), 0);
    }

    function testRefundAfterDeadline() public {
        uint256 id = _create();
        vm.warp(block.timestamp + DEADLINE + 1);

        uint256 payerBefore = token.balanceOf(payer);
        vm.prank(payer);
        escrow.refund(id);
        assertEq(uint256(escrow.getEscrow(id).state), uint256(AevumEscrow.State.REFUNDED));
        assertEq(token.balanceOf(payer), payerBefore + AMOUNT);
        assertEq(token.balanceOf(address(escrow)), 0);
    }

    function testIdsIncrement() public {
        uint256 id0 = _create();
        uint256 id1 = _create();
        assertEq(id0, 0);
        assertEq(id1, 1);
        assertEq(escrow.nextId(), 2);
    }

    // --- reverts: state machine ---

    function testReleaseBeforeDeliveredReverts() public {
        uint256 id = _create();
        vm.prank(payer);
        vm.expectRevert(AevumEscrow.NotDelivered.selector);
        escrow.release(id);
    }

    function testDoubleReleaseReverts() public {
        uint256 id = _create();
        vm.prank(payee);
        escrow.markDelivered(id);
        vm.prank(payer);
        escrow.release(id);
        vm.prank(payer);
        vm.expectRevert(AevumEscrow.NotDelivered.selector);
        escrow.release(id);
    }

    function testRefundBeforeDeadlineReverts() public {
        uint256 id = _create();
        vm.prank(payer);
        vm.expectRevert(AevumEscrow.DeadlineNotPassed.selector);
        escrow.refund(id);
    }

    function testRefundAfterDeliveredReverts() public {
        uint256 id = _create();
        vm.prank(payee);
        escrow.markDelivered(id);
        vm.warp(block.timestamp + DEADLINE + 1);
        vm.prank(payer);
        vm.expectRevert(AevumEscrow.NotFunded.selector);
        escrow.refund(id);
    }

    function testDoubleRefundReverts() public {
        uint256 id = _create();
        vm.warp(block.timestamp + DEADLINE + 1);
        vm.prank(payer);
        escrow.refund(id);
        vm.prank(payer);
        vm.expectRevert(AevumEscrow.NotFunded.selector);
        escrow.refund(id);
    }

    function testDoubleDeliverReverts() public {
        uint256 id = _create();
        vm.prank(payee);
        escrow.markDelivered(id);
        vm.prank(payee);
        vm.expectRevert(AevumEscrow.NotFunded.selector);
        escrow.markDelivered(id);
    }

    // --- reverts: caller checks ---

    function testMarkDeliveredWrongCallerReverts() public {
        uint256 id = _create();
        vm.prank(payer); // payer is NOT the payee
        vm.expectRevert(AevumEscrow.NotPayee.selector);
        escrow.markDelivered(id);
        vm.prank(stranger);
        vm.expectRevert(AevumEscrow.NotPayee.selector);
        escrow.markDelivered(id);
    }

    function testReleaseWrongCallerReverts() public {
        uint256 id = _create();
        vm.prank(payee);
        escrow.markDelivered(id);
        vm.prank(payee); // payee is NOT the payer
        vm.expectRevert(AevumEscrow.NotPayer.selector);
        escrow.release(id);
        vm.prank(stranger);
        vm.expectRevert(AevumEscrow.NotPayer.selector);
        escrow.release(id);
    }

    function testRefundWrongCallerReverts() public {
        uint256 id = _create();
        vm.warp(block.timestamp + DEADLINE + 1);
        vm.prank(payee);
        vm.expectRevert(AevumEscrow.NotPayer.selector);
        escrow.refund(id);
        vm.prank(stranger);
        vm.expectRevert(AevumEscrow.NotPayer.selector);
        escrow.refund(id);
    }

    // --- reverts: input validation ---

    function testCreateZeroAmountReverts() public {
        vm.prank(payer);
        vm.expectRevert(AevumEscrow.ZeroAmount.selector);
        escrow.createEscrow(payee, 0, block.timestamp + DEADLINE, "zero");
    }

    function testCreatePastDeadlineReverts() public {
        vm.prank(payer);
        vm.expectRevert(AevumEscrow.DeadlineInPast.selector);
        escrow.createEscrow(payee, AMOUNT, block.timestamp - 1, "past");
    }

    function testCreateZeroPayeeReverts() public {
        vm.prank(payer);
        vm.expectRevert(AevumEscrow.ZeroAddress.selector);
        escrow.createEscrow(address(0), AMOUNT, block.timestamp + DEADLINE, "no payee");
    }

    function testCreateInsufficientAllowanceReverts() public {
        // fresh payer with balance but NO approval
        address fresh = makeAddr("fresh");
        token.mint(fresh, AMOUNT);
        vm.prank(fresh);
        vm.expectRevert(); // SafeERC20 bubbles the mock's "allowance" revert
        escrow.createEscrow(payee, AMOUNT, block.timestamp + DEADLINE, "no approval");
    }

    function testConstructorZeroTokenReverts() public {
        vm.expectRevert(AevumEscrow.ZeroAddress.selector);
        new AevumEscrow(address(0));
    }
}
