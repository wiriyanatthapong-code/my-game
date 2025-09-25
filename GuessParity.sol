// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC1155/ERC1155.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * CatSkins1155 (+Game Balance)
 * - ตั้งราคาแต่ละ skinId ด้วย wei
 * - เติม/ถอนเหรียญเข้า "ยอดเกม" (deposit/withdraw)
 * - ซื้อสกินด้วยยอดเกม (buyWithBalance) หรือจ่ายตรง (buy/buyFor)
 */
contract CatSkins1155 is ERC1155, Ownable, ReentrancyGuard {
    mapping(uint256 => uint256) public priceWei;    // skinId => price (wei)
    mapping(address => uint256) public gameBalance; // user => balance (wei)

    event PriceSet(uint256 indexed id, uint256 priceWei);
    event Purchased(address indexed to, uint256 indexed id, uint256 paidWei);
    event Deposit(address indexed from, uint256 amount);
    event Withdraw(address indexed to, uint256 amount);

    // OZ v5: ส่ง initialOwner ให้ Ownable
    constructor(string memory uri_) ERC1155(uri_) Ownable(msg.sender) {}

    // ส่งตรงมาที่สัญญา -> นับเป็นยอดเกม
    receive() external payable {
        gameBalance[msg.sender] += msg.value;
        emit Deposit(msg.sender, msg.value);
    }

    // ===== Admin =====
    function setPrice(uint256 id, uint256 price) external onlyOwner {
        priceWei[id] = price;
        emit PriceSet(id, price);
    }

    function setPrices(uint256[] calldata ids, uint256[] calldata prices) external onlyOwner {
        require(ids.length == prices.length, "len mismatch");
        for (uint256 i; i < ids.length; i++) {
            priceWei[ids[i]] = prices[i];
            emit PriceSet(ids[i], prices[i]);
        }
    }

    // ตั้งราคาเริ่มต้นครั้งเดียว (owner)
    function seedDefaultPrices() external onlyOwner {
        // ตั้งเฉพาะครั้งแรก ป้องกันกดซ้ำ
        require(
            priceWei[2] == 0 && priceWei[3] == 0 && priceWei[4] == 0 && priceWei[5] == 0,
            "already seeded"
        );
        priceWei[2] = 200_000_000_000_000; // 0.000200 BNB
        priceWei[3] = 300_000_000_000_000; // 0.000300 BNB
        priceWei[4] = 500_000_000_000_000; // 0.000500 BNB
        priceWei[5] = 400_000_000_000_000; // 0.000400 BNB

        emit PriceSet(2, priceWei[2]);
        emit PriceSet(3, priceWei[3]);
        emit PriceSet(4, priceWei[4]);
        emit PriceSet(5, priceWei[5]);
    }

    // ===== Game balance =====
    function deposit() external payable {
        require(msg.value > 0, "no value");
        gameBalance[msg.sender] += msg.value;
        emit Deposit(msg.sender, msg.value);
    }

    function withdraw(uint256 amount) external nonReentrant {
        require(amount > 0, "zero");
        require(gameBalance[msg.sender] >= amount, "not enough");
        gameBalance[msg.sender] -= amount;
        (bool ok, ) = payable(msg.sender).call{value: amount}("");
        require(ok, "withdraw failed");
        emit Withdraw(msg.sender, amount);
    }

    // ===== Purchase =====
    function buyWithBalance(uint256 id) external nonReentrant {
        uint256 p = priceWei[id];
        require(p > 0, "not listed");
        require(gameBalance[msg.sender] >= p, "balance not enough");
        gameBalance[msg.sender] -= p;
        _mint(msg.sender, id, 1, "");
        emit Purchased(msg.sender, id, p);
    }

    // ซื้อแบบจ่ายตรง (ไม่ผ่านยอดเกม)
    function buy(uint256 id) external payable nonReentrant {
        uint256 p = priceWei[id];
        require(p > 0, "not listed");
        require(msg.value == p, "price mismatch");
        _mint(msg.sender, id, 1, "");
        emit Purchased(msg.sender, id, p);
    }

    function buyFor(address to, uint256 id) external payable nonReentrant {
        require(to != address(0), "zero");
        uint256 p = priceWei[id];
        require(p > 0, "not listed");
        require(msg.value == p, "price mismatch");
        _mint(to, id, 1, "");
        emit Purchased(to, id, p);
    }
}


0x11eB409E6Dd52D9F2828E4420a1024fa4b68f1c1 ใช้ได้