FROM ubuntu:24.04

# Note that it is possible to specify a sequence of RUN commands, but there
# are various issues with this practice. The first issue is that each separate
# RUN command creates an extra layer of information that is stored with the
# container, which significantly bloats the image. Essentially these layers are
# diffs, so if we extract the opencilk tar in a step separate from removing the
# extracted files then Docker still stores those files in one of the layers, thus
# causing the Docker image to increase in size.

# Step 1: Install build dependencies (TODO: may be possible to install less)
# Step 2: Remove the default ubuntu user
# Step 3: Remove the build files and apt-get cache files
# Step 4: Remove messagebus from statoverride if the group does not exist
#         (this fixes some issues with apt/dpkg)
RUN echo "Installing packages..." \
  && apt-get update -qq > /dev/null \
  && apt-get install -qqy --no-install-recommends \
    bazel-bootstrap \
    bsdextrautils \
    clang \
    cmake \
    curl \
    git \
    git-lfs \
    less \
    libjemalloc-dev \
    libgoogle-perftools-dev \
    libpython3-stdlib \
    libpython3-dev \
    libssl-dev \
    lld \
    make \
    python-is-python3 \
    python3 \
    python3-dev \
    python3-numpy \
    python3-optuna \
    python3-pip \
    python3-pybind11 \
    python3-venv \
    pybind11-dev \
    software-properties-common \
    sudo \
    texlive-fonts-extra \
    texlive-latex-base \
    texlive-latex-extra \
    texlive-latex-recommended \
    texlive-plain-generic \
    texlive-publishers \
    vim \
    zlib1g-dev \
    > /dev/null \
  && userdel -r ubuntu 2>&1 >/dev/null \
  && echo "set bell-style none" >> /etc/inputrc \
  && echo "Cleaning temporary files..." \
  && rm -rf /var/lib/apt/lists/* \
  && echo "DOCKER IMAGE BUILT"

# entrypoint is used to update uid/gid and then run the users command
COPY entrypoint.sh /entrypoint.sh
ENTRYPOINT ["/entrypoint.sh"]
CMD ["/bin/bash"]

COPY apt-recording-funcs /etc/skel/.apt-recording
