// SPDX-License-Identifier: UNLICENSED
pragma solidity 0.8.28;

// Un point représente un bon de réservation fictif, sans valeur monétaire.
contract CarnetPoints {
    address private immutable atelier = msg.sender;
    mapping(address => uint256) public points;

    error AtelierRequis();

    function crediter(address membre, uint256 nombre) external {
        if (msg.sender != atelier) revert AtelierRequis();
        points[membre] += nombre;
    }
}

abstract contract Atelier {
    address public immutable responsable = msg.sender;
    CarnetPoints public immutable carnet = new CarnetPoints();
    address public titulaire;

    error AccesRefuse();
    error TitulaireInvalide();

    event PlaceAttribuee(address indexed ancien, address indexed nouveau);

    // Le responsable valide les changements de titulaire de la dernière place.
    function attribuer(address nouveau) external {
        if (msg.sender != responsable) revert AccesRefuse();
        address ancien = titulaire;
        if (nouveau == address(0) || nouveau == ancien) revert TitulaireInvalide();

        titulaire = nouveau;
        emit PlaceAttribuee(ancien, nouveau);
        if (ancien != address(0)) _rembourser(ancien);
    }

    function _rembourser(address ancien) internal virtual;
}
