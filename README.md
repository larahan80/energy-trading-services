# Energy Trading Services

Decentralized platform for energy commodity trading with integrated risk management and automated settlement.

## Core Trading Features

Traders register with initial margin deposits and undergo verification before accessing markets. Each trade execution validates margin requirements and risk scores against trader-specific limits. The platform tracks portfolio positions across multiple commodities with real-time P&L calculations.

**Risk Management**
- Margin balance validation before trade execution
- Per-trader risk limits enforced at contract level
- Automated margin calls through insufficient-margin errors
- Position-level unrealized P&L tracking

**Settlement Process**

Owner-controlled settlement function calculates realized P&L by comparing execution prices with final settlement prices. Trades move from "pending" to "settled" status, creating permanent settlement records on-chain.

Using signed integers for P&L handles both profits and losses naturally. Portfolio aggregation uses composite keys (trader + commodity) for efficient multi-asset position tracking.
