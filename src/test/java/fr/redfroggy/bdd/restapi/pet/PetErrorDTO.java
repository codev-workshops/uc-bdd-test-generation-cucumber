package fr.redfroggy.bdd.restapi.pet;

import java.util.List;

public final class PetErrorDTO {

    private final int status;

    private final String error;

    private final String message;

    private final List<String> fields;

    public PetErrorDTO(int status, String error, String message, List<String> fields) {
        this.status = status;
        this.error = error;
        this.message = message;
        this.fields = fields;
    }

    public int getStatus() {
        return status;
    }

    public String getError() {
        return error;
    }

    public String getMessage() {
        return message;
    }

    public List<String> getFields() {
        return fields;
    }
}
