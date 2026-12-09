.. _installation:

Installation
############

Download links
==============

The following installers are available for different operating systems:

.. list-table:: Available Installers
   :header-rows: 1
   :widths: 60 40

   * - `Installer Link <https://github.com/ansys/pyaedt-toolkits-antenna/releases/latest>`_
     - Operating System
   * - `Download <https://github.com/ansys/pyaedt-toolkits-antenna/releases/latest/download/Antenna-Toolkit-Installer-windows.exe>`_
     - Windows
   * - `Download <https://github.com/ansys/pyaedt-toolkits-antenna/releases/latest/download/Antenna-Toolkit-x86_64.AppImage>`_
     - Linux x86_64 (glibc 2.28 or later)

Visit the `Releases
<https://github.com/ansys/pyaedt-toolkits-antenna/releases>`__ page and pull
down the latest installer.

Installing the ``Antenna Toolkit``
==================================

.. tab-set::

  .. tab-item:: Windows

    First step is installing the ``Antenna Toolkit``. In order to do so, follow the next steps.

    #. Download the necessary installer from the `latest available release <https://github.com/ansys/pyaedt-toolkits-antenna/releases/latest>`_.
       The file should be named ``Antenna-Toolkit-Installer.exe``.

    #. Execute the installer.

    #. Search for the ``Antenna Toolkit`` and run it.

    The ``Antenna Toolkit`` window should appear at this stage.

  .. tab-item:: Linux

    The ``Antenna Toolkit`` is distributed as a single AppImage file that bundles
    Python and every dependency. It does not need an installation, administrator
    privileges or ``libfuse2``.

    Supported distributions are those with glibc 2.28 or later and a graphical
    desktop, for example:

    * Ubuntu 22.04 and 24.04
    * Debian 12
    * Red Hat Enterprise Linux and Rocky Linux 8 and 9
    * Fedora
    * openSUSE Leap 15.6

    To run the ``Antenna Toolkit``, follow these steps.

    #. Download ``Antenna-Toolkit-x86_64.AppImage`` from the
       `latest available release <https://github.com/ansys/pyaedt-toolkits-antenna/releases/latest>`_.

    #. Make the file executable and run it:

       .. code:: shell

         chmod +x Antenna-Toolkit-x86_64.AppImage
         ./Antenna-Toolkit-x86_64.AppImage

    The ``Antenna Toolkit`` window should appear at this stage.

    The AppImage mounts itself with FUSE when the system allows it. Otherwise, it
    extracts itself to a temporary directory, which makes the first start slower.
    Set ``TMPDIR`` to choose another location for this directory.

    To uninstall the ``Antenna Toolkit``, delete the AppImage file.


Python installation
===================

The Antenna Toolkit can be installed like any other open source package.
From PyPI, you can either install both the backend and user interface (UI)
methods or install only the backend methods.
To install both the backend and UI methods, run this command:

.. code:: bash

    pip install "ansys-aedt-toolkits-antenna[ui]"

If you only need the Antenna Toolkit API, install only the backend methods with this
command:

.. code:: bash

    pip install ansys-aedt-toolkits-antenna


For developers
==============

You can be up and running with four lines of code:

.. code:: bash

   git clone https://github.com/ansys/pyaedt-toolkits-antenna
   cd pyaedt-toolkits-antenna
   pip install -e ".[ui]"

Now you can run it with:

.. code:: bash

   run_toolkit

**Details**

Installing Pytools installer in developer mode allows you to modify the source
and enhance it.

Before contributing to the project, please refer to the `PyAnsys Developer's
guide`_. You need to follow these steps:

#. Start by cloning this repository:

   .. code:: bash

      git clone https://github.com/ansys/pyaedt-toolkits-antenna

#. Create a fresh-clean Python environment and activate it. Refer to the
   official `venv`_ documentation if you require further information:

   .. code:: bash

      # Create a virtual environment
      python -m venv .venv
      # Activate it in a POSIX system
      source .venv/bin/activate
      # Activate it in Windows CMD environment
      .venv\Scripts\activate.bat
      # Activate it in Windows Powershell
      .venv\Scripts\Activate.ps1

#. Install the project in editable mode:

   .. code:: bash

      python -m pip install -e . --group tests --group doc

#. Finally, verify your development installation by running:

   .. code:: bash

      pytest tests -v

Style and testing
-----------------

This project uses `pre-commit <https://pre-commit.com/>`_. Install with:

.. code::

   pip install pre-commit
   run pre-commit install

This now runs ``pre-commit`` for each commit to ensure you follow project
style guidelines. For example:

.. code::

   git commit -am 'fix style'
   isort....................................................................Passed
   black....................................................................Passed
   blacken-docs.............................................................Passed
   flake8...................................................................Passed
   codespell................................................................Passed
   pydocstyle...............................................................Passed
   check for merge conflicts................................................Passed
   debug statements (python)................................................Passed
   check yaml...............................................................Passed
   trim trailing whitespace.................................................Passed
   Validate GitHub Workflows................................................Passed

If you need to run it again on all files and not just staged files, run:

.. code::

   run pre-commit run --all-files

Local build
-----------

This app can be deployed as a 'frozen' app using `pyinstaller
<https://pypi.org/project/pyinstaller/>`_ with:

.. code::

   pip install -e .[freeze]
   run pyinstaller frozen.spec

This generates app files at ``dist/antenna_toolkit`` and you
can run it locally by executing ``Antenna Toolkit.exe``.

To build the Linux AppImage, clone the
`PyAEDT Common Toolkit <https://github.com/ansys/pyaedt-toolkits-common>`_
and run its build script inside the ``manylinux_2_28`` image:

.. code:: bash

   docker run --rm -v "$PWD:/src" -w /src \
       -v /path/to/pyaedt-toolkits-common/.github/actions/build-appimage:/appimage:ro \
       -e APP_ID=antenna_toolkit -e APP_NAME="Antenna Toolkit" \
       -e ENTRY_MODULE=ansys.aedt.toolkits.antenna.run_toolkit \
       -e ICON=installer/assets/antenna.png -e APPIMAGE_EXTRACT_AND_RUN=1 \
       quay.io/pypa/manylinux_2_28_x86_64 bash /appimage/build_appimage.sh

For more information on how to create a standalone executable, refer to this section:
`How to distribute
<https://aedt.common.toolkit.docs.pyansys.com/version/stable/distributing.html>`_.



Documentation
-------------
For building documentation, you can either run the usual rules provided in the
`Sphinx`_ Makefile:

.. code:: bash

    pip install -e . --group doc
    doc/make.bat html
    # subsequently open the documentation with (under Linux):
    <your_browser_name> doc/html/index.html

.. LINKS AND REFERENCES
.. _PyAnsys Developer's guide: https://dev.docs.pyansys.com/
.. _Sphinx: https://www.sphinx-doc.org/en/master/
.. _pip: https://pypi.org/project/pip/
.. _venv: https://docs.python.org/3/library/venv.html