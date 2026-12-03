package fr.redfroggy.bdd.restapi.pet;

import java.util.List;

/**
 * Pageable response of GET /api/pets: the requested page of pets plus page metadata.
 * {@code page} is zero-based.
 */
public final class PetPageDTO {

    private final List<PetDTO> content;

    private final int page;

    private final int size;

    private final long totalElements;

    private final int totalPages;

    public PetPageDTO(List<PetDTO> content, int page, int size, long totalElements) {
        this.content = content;
        this.page = page;
        this.size = size;
        this.totalElements = totalElements;
        this.totalPages = (int) ((totalElements + size - 1) / size);
    }

    public List<PetDTO> getContent() {
        return content;
    }

    public int getPage() {
        return page;
    }

    public int getSize() {
        return size;
    }

    public long getTotalElements() {
        return totalElements;
    }

    public int getTotalPages() {
        return totalPages;
    }

    public boolean isFirst() {
        return page == 0;
    }

    public boolean isLast() {
        return page >= totalPages - 1;
    }
}
