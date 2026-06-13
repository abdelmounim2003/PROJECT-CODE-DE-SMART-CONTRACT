// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

/**
 * @title BADConteneur
 * @dev Prototype smart contract for managing container controls
 *      between Algeciras and Casablanca ports.
 *
 * IMPORTANT NOTE (PFE prototype):
 * - This contract is intentionally simplified for educational purposes.
 * - It illustrates the core business logic (recording controls
 *   and deciding on re‑inspection) without all security and
 *   traceability mechanisms required in production.
 *
 * PERSPECTIVES / LIMITATIONS (to mention in the thesis):
 * 1) Access control / digital identity:
 *    - In this prototype, there is NO access control mechanism
 *      (any address can call the public functions).
 *    - In a future version, it would be necessary to integrate
 *      role management (e.g. modifiers onlyOwner, onlyCustoms,
 *      onlyPortAuthority, etc.) and/or a digital identity
 *      mechanism (PKI, certificates, decentralized identity)
 *      to ensure that only authorized entities (Customs, ANP,
 *      PortNet, port authorities) can write to the registry.
 *
 * 2) Timestamps and events:
 *    - This prototype does not yet use block.timestamp or events.
 *    - In an improved version, each important action
 *      (control recording, seal update, decision) should:
 *        * be timestamped (via block.timestamp) to strengthen
 *          temporal traceability;
 *        * emit an event (e.g. ControlRecorded,
 *          SealUpdated, DecisionTaken) to facilitate
 *          audit, off‑chain listening and integration with
 *          other systems (dashboards, PortNet, Customs IT, etc.).
 */

contract BADConteneur {

    enum StatutControle { Inconnu, Conforme, NonConforme }
    enum StatutScelle { NonRenseigne, Intact, Ouvert }

    struct Conteneur {
        bool existe;
        StatutControle controleOrigine;
        StatutScelle scelleDepart;
        StatutScelle scelleArrivee;
        bool alerteIoT;
    }

    mapping(string => Conteneur) private conteneurs;

    /**
     * @dev Register the control performed at origin (Algeciras).
     * @param idConteneur Container identifier.
     * @param conforme true if the control is compliant, false otherwise.
     * @param scelleIntact true if the seal at departure is intact, false if open.
     */
    function enregistrerControleOrigine(
        string memory idConteneur,
        bool conforme,
        bool scelleIntact
    ) public {
        Conteneur storage c = conteneurs[idConteneur];
        c.existe = true;
        c.controleOrigine = conforme ? StatutControle.Conforme : StatutControle.NonConforme;
        c.scelleDepart = scelleIntact ? StatutScelle.Intact : StatutScelle.Ouvert;

        // FUTURE WORK:
        // - Emit an event ControlRecorded(idConteneur, conforme, scelleIntact, block.timestamp);
    }

    /**
     * @dev Update the seal status on arrival (Casablanca).
     * @param idConteneur Container identifier.
     * @param scelleIntact true if the seal on arrival is intact, false if open.
     */
    function mettreAJourScelleArrivee(
        string memory idConteneur,
        bool scelleIntact
    ) public {
        Conteneur storage c = conteneurs[idConteneur];
        require(c.existe, "Conteneur inconnu");

        c.scelleArrivee = scelleIntact ? StatutScelle.Intact : StatutScelle.Ouvert;

        // FUTURE WORK:
        // - Emit an event SealUpdated(idConteneur, scelleIntact, block.timestamp);
    }

    /**
     * @dev Register a potential IoT integrity alert.
     * @param idConteneur Container identifier.
     * @param alerte true if an integrity alert is detected.
     */
    function enregistrerAlerteIoT(
        string memory idConteneur,
        bool alerte
    ) public {
        Conteneur storage c = conteneurs[idConteneur];
        require(c.existe, "Conteneur inconnu");

        c.alerteIoT = alerte;

        // FUTURE WORK:
        // - Emit an event IoTAlertRecorded(idConteneur, alerte, block.timestamp);
    }

    /**
     * @dev Decide whether a re‑control is necessary at Casablanca.
     * @param idConteneur Container identifier.
     * @return recontroleNecessaire true if a second control is required, false otherwise.
     */
    function decisionRecontrole(
        string memory idConteneur
    ) public view returns (bool recontroleNecessaire) {
        Conteneur storage c = conteneurs[idConteneur];

        // No prior data => prudence: re‑control
        if (!c.existe) {
            return true;
        }

        if (c.controleOrigine != StatutControle.Conforme) {
            return true;
        }

        if (c.scelleArrivee != StatutScelle.Intact) {
            return true;
        }

        if (c.alerteIoT) {
            return true;
        }

        // "Green" case: compliant, intact seals, no alert
        return false;
    }

    /**
     * @dev Read container information for UI display.
     */
    function consulterConteneur(
        string memory idConteneur
    )
        public
        view
        returns (
            bool existe,
            StatutControle controleOrigine,
            StatutScelle scelleDepart,
            StatutScelle scelleArrivee,
            bool alerteIoT
        )
    {
        Conteneur storage c = conteneurs[idConteneur];
        return (c.existe, c.controleOrigine, c.scelleDepart, c.scelleArrivee, c.alerteIoT);
    }
}
