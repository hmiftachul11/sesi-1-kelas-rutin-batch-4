// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

contract LiskGarden {
    enum GrowthStage { SEED, SPROUT, GROWING, BLOOMING }

    struct Plant {
        uint256 id;
        address owner;
        GrowthStage stage;
        uint256 plantedDate;
        uint256 lastWatered;
        uint8 waterLevel;
        bool exists;
        bool isDead;
    }

    mapping(uint256 => Plant) public plants;

    mapping(address => uint256[]) public userPlants;

    uint256 public plantCounter;

    address public owner;

    uint256 public constant PLANT_PRICE = 0.001 ether;

    uint256 public constant HARVEST_REWARD = 0.003 ether;

    uint256 public constant STAGE_DURATION = 1 minutes;

    uint256 public  constant DEPLETION_TIME = 30 seconds;

    uint8 public constant WATER_DEPLETION_RATE = 2;

    event PlantSeeded(address indexed owner, uint256 indexed plantId);

    event PlantWatered(uint256 indexed plantId, uint8 newWaterLevel);

    event PlantHarvested(uint256 indexed plantId, address indexed owner, uint256 reward);

    event StageAdvanced(uint256 indexed plantId, GrowthStage newStage);

    event PlantDied(uint256 indexed plantId);

    constructor() {
        owner = msg.sender;
        plantCounter = 0;
    }

    function plantSeed() external payable returns (uint256) {
    require(msg.value >= PLANT_PRICE, "Sent 0.001 ETH to plant");
    plantCounter += 1;
    uint256 id = plantCounter;

    Plant memory p = Plant({
        id: id,
        owner: msg.sender,
        stage: GrowthStage.SEED,
        plantedDate: block.timestamp,
        lastWatered: block.timestamp,
        waterLevel: 100,
        exists: true,
        isDead: false
    });

    plants[id] = p;
    userPlants[msg.sender].push(id);

    emit PlantSeeded(msg.sender, id);
    return id;
}

    function calculateWaterLevel(uint256 plantId) public view returns (uint8) {
    Plant memory p = plants[plantId];
    if (!p.exists || p.isDead) {
        return 0;
    }

    uint256 timeSince = block.timestamp - p.lastWatered;
    uint256 intervals = timeSince / DEPLETION_TIME;
    uint256 waterLost = intervals * uint256(WATER_DEPLETION_RATE); 

    if (waterLost >= uint256(p.waterLevel)) {
        return 0;
    } else {
        return uint8(uint256(p.waterLevel) - waterLost);
    }
}

    function updateWaterLevel(uint256 plantId) internal {
    Plant storage p = plants[plantId];
    if (!p.exists || p.isDead) {
        return;
    }

    uint8 currentWater = calculateWaterLevel(plantId);
    p.waterLevel = currentWater;

    if (currentWater == 0 && !p.isDead) {
        p.isDead = true;
        emit PlantDied(plantId);
    }
}

    function waterPlant(uint256 plantId) external {
    Plant storage p = plants[plantId];
    require(p.exists, "Plant tidak ada");
    require(p.owner == msg.sender, "Bukan pemilik");
    require(!p.isDead, "Plant sudah mati");

    p.waterLevel = 100;
    p.lastWatered = block.timestamp;

    emit PlantWatered(plantId, p.waterLevel);

    updatePlantStage(plantId);
}

    function updatePlantStage(uint256 plantId) public {
    Plant storage p = plants[plantId];
    require(p.exists, "Plant tidak ada");

    updateWaterLevel(plantId);
    if (p.isDead) {
        return;
    }

    uint256 timeSince = block.timestamp - p.plantedDate;
    GrowthStage oldStage = p.stage;
    GrowthStage newStage = oldStage;

    if (timeSince >= 3 * STAGE_DURATION) {
        newStage = GrowthStage.BLOOMING;
    } else if (timeSince >= 2 * STAGE_DURATION) {
        newStage = GrowthStage.GROWING;
    } else if (timeSince >= 1 * STAGE_DURATION) {
        newStage = GrowthStage.SPROUT;
    } else {
        newStage = GrowthStage.SEED;
    }

    if (newStage != oldStage) {
        p.stage = newStage;
        emit StageAdvanced(plantId, newStage);
    }
}

    function harvestPlant(uint256 plantId) external {
    Plant storage p = plants[plantId];
    require(p.exists, "Plant tidak ada");
    require(p.owner == msg.sender, "Bukan pemilik");
    require(!p.isDead, "Plant sudah mati");

    updatePlantStage(plantId);
    require(p.stage == GrowthStage.BLOOMING, "Belum BLOOMING");

    p.exists = false;

    emit PlantHarvested(plantId, msg.sender, HARVEST_REWARD);

    (bool success, ) = msg.sender.call{value: HARVEST_REWARD}("");
    require(success, "Transfer reward gagal");
}

    function getPlant(uint256 plantId) external view returns (Plant memory) {
        Plant memory plant = plants[plantId];
        plant.waterLevel = calculateWaterLevel(plantId);
        return plant;
    }

    function getUserPlants(address user) external view returns (uint256[] memory) {
        return userPlants[user];
    }

    function withdraw() external {
        require(msg.sender == owner, "Bukan owner");
        (bool success, ) = owner.call{value: address(this).balance}("");
        require(success, "Transfer gagal");
    }

    receive() external payable {}
}