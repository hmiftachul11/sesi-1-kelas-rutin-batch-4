// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

contract SimplePlant {
    // State variables (TODO 1)
    string public plantName;
    uint256 public plantId;
    uint256 public waterLevel;  // Max 100 (like a percentage)
    uint256 public plantedTime;
    bool public isAlive;

    // Events for transparency
    event Watered(uint256 newWaterLevel);
    event PlantDied();

    // Constructor (TODO 2)
    constructor(string memory _name, uint256 _id) {
        require(bytes(_name).length > 0, "Name cannot be empty");
        plantName = _name;
        plantId = _id;
        waterLevel = 100;  // Start fully watered
        plantedTime = block.timestamp;
        isAlive = true;
    }

    // Water the plant (TODO 3)
    function water() public {
        require(isAlive, "Plant is dead");
        require(waterLevel < 100, "Plant is already fully watered");

        waterLevel = 100;  // Reset to max
        emit Watered(waterLevel);
    }

    // Get plant age in seconds (TODO 4)
    function getAge() public view returns (uint256) {
        return block.timestamp - plantedTime;
    }

    // Optional: Add a function to check if the plant is dead (e.g., if waterLevel == 0)
    function checkHealth() public {
        if (waterLevel == 0 && isAlive) {
            isAlive = false;
            emit PlantDied();
        }
    }
}