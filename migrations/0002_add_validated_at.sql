-- Añade la fecha de la última validación completa en la Federación.
-- No modifica ni elimina los datos actuales ni el histórico existente.
ALTER TABLE current_data ADD COLUMN validated_at TEXT;
