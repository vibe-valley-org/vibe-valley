class_name ContractLibrary
extends Resource
## Liste des modèles de contrats disponibles.

@export var contracts: Array[ContractData] = []


func get_by_id(id: StringName) -> ContractData:
    for contract in contracts:
        if contract.id == id:
            return contract
    return null


func get_by_slot(slot: int) -> Array[ContractData]:
    var result: Array[ContractData] = []
    for contract in contracts:
        if contract.slot == slot:
            result.append(contract)
    return result
