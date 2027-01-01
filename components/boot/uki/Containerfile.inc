FROM rootfs AS kernel-split
RUN mkdir /kernel && \
    bootc container split-kernel-and-rootfs --rootfs / --output /kernel

# buildc builds the kernel-split stage first and passes its stored image as SPLIT_BASE.
FROM ${SPLIT_BASE} AS split

FROM split AS sealed-uki
ARG COMPOSEFS_DIGEST
# Do not mount a tmpfs on /var/tmp. bootc copies the whole image there and the copy can be larger than the memory.
RUN --mount=type=bind,from=split,target=/target \
    --mount=type=bind,from=split,source=/kernel,target=/kernel \
    --mount=type=bind,from=ctx,source=@COMPONENT@/canary,target=/canary,ro \
    --mount=type=bind,from=ctx,source=@COMPONENT@/seal.sh,target=/seal.sh,ro \
    --mount=type=secret,id=mok_privkey,target=/run/secrets/mok_privkey,required=false \
    --mount=type=secret,id=pcr_privkey,target=/run/secrets/pcr_privkey,required=false \
    --mount=type=tmpfs,target=/tmp \
    bash /seal.sh

FROM split
COPY --from=sealed-uki /out/*.efi /boot/EFI/Linux/
