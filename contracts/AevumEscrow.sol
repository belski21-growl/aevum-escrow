// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/// @title AevumEscrow — invoice escrow in a single ERC-20 (tUSD8) on Aevum Testnet.
/// @notice Payer locks funds -> payee marks delivered -> payer releases.
///         If the deadline passes without delivery, the payer can refund.
///         No owner, no fees, no upgradeability.
contract AevumEscrow is ReentrancyGuard {
    using SafeERC20 for IERC20;

    enum State {
        FUNDED, // funds locked
        DELIVERED, // payee marked the invoice delivered
        RELEASED, // payer released funds to payee
        REFUNDED // payer refunded after deadline, undelivered
    }

    struct Escrow {
        address payer;
        address payee;
        address token;
        uint256 amount;
        uint256 deadline;
        string memo;
        State state;
    }

    /// @notice The single settlement token (tUSD8 on Aevum Testnet).
    IERC20 public immutable token;

    uint256 public nextId;
    mapping(uint256 => Escrow) private _escrows;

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

    error ZeroAddress();
    error ZeroAmount();
    error DeadlineInPast();
    error NotPayer();
    error NotPayee();
    error NotFunded();
    error NotDelivered();
    error AlreadyDelivered();
    error DeadlineNotPassed();

    constructor(address token_) {
        if (token_ == address(0)) revert ZeroAddress();
        token = IERC20(token_);
    }

    /// @notice Lock `amount` of the settlement token for `payee` until `deadline`.
    /// @dev Caller must approve this contract for at least `amount` first.
    function createEscrow(address payee, uint256 amount, uint256 deadline, string calldata memo)
        external
        nonReentrant
        returns (uint256 id)
    {
        if (payee == address(0)) revert ZeroAddress();
        if (amount == 0) revert ZeroAmount();
        if (deadline <= block.timestamp) revert DeadlineInPast();

        id = nextId++;
        _escrows[id] = Escrow({
            payer: msg.sender,
            payee: payee,
            token: address(token),
            amount: amount,
            deadline: deadline,
            memo: memo,
            state: State.FUNDED
        });

        token.safeTransferFrom(msg.sender, address(this), amount);
        emit EscrowCreated(id, msg.sender, payee, amount, deadline, memo);
    }

    /// @notice Payee confirms the invoice was delivered.
    function markDelivered(uint256 id) external {
        Escrow storage e = _escrows[id];
        if (e.state != State.FUNDED) revert NotFunded();
        if (msg.sender != e.payee) revert NotPayee();
        e.state = State.DELIVERED;
        emit Delivered(id);
    }

    /// @notice Payer releases locked funds to the payee. Only after delivery.
    function release(uint256 id) external nonReentrant {
        Escrow storage e = _escrows[id];
        if (msg.sender != e.payer) revert NotPayer();
        if (e.state != State.DELIVERED) revert NotDelivered();
        e.state = State.RELEASED;
        token.safeTransfer(e.payee, e.amount);
        emit Released(id, e.amount);
    }

    /// @notice Payer reclaims locked funds after the deadline, only if not delivered.
    function refund(uint256 id) external nonReentrant {
        Escrow storage e = _escrows[id];
        if (msg.sender != e.payer) revert NotPayer();
        if (e.state != State.FUNDED) revert NotFunded();
        if (block.timestamp <= e.deadline) revert DeadlineNotPassed();
        e.state = State.REFUNDED;
        token.safeTransfer(e.payer, e.amount);
        emit Refunded(id, e.amount);
    }

    /// @notice Full escrow record for `id`.
    function getEscrow(uint256 id) external view returns (Escrow memory) {
        return _escrows[id];
    }
}
