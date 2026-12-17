.. image:: https://raw.githubusercontent.com/ansys/pyaedt-toolkits-antenna/main/doc/source/_static/banner.svg
   :alt: Antenna Toolkit: pick an antenna from the catalog, synthesize it, and analyze it in AEDT.
   :width: 100%

Antenna Toolkit
===============

|pyansys| |pypi| |PyPIact| |PythonVersion| |Nightly| |coverage| |MIT| |black|

.. |pyansys| image:: https://img.shields.io/badge/Py-Ansys-ffc107.svg?labelColor=black&logo=data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAIAAACQkWg2AAABDklEQVQ4jWNgoDfg5mD8vE7q/3bpVyskbW0sMRUwofHD7Dh5OBkZGBgW7/3W2tZpa2tLQEOyOzeEsfumlK2tbVpaGj4N6jIs1lpsDAwMJ278sveMY2BgCA0NFRISwqkhyQ1q/Nyd3zg4OBgYGNjZ2ePi4rB5loGBhZnhxTLJ/9ulv26Q4uVk1NXV/f///////69du4Zdg78lx//t0v+3S88rFISInD59GqIH2esIJ8G9O2/XVwhjzpw5EAam1xkkBJn/bJX+v1365hxxuCAfH9+3b9/+////48cPuNehNsS7cDEzMTAwMMzb+Q2u4dOnT2vWrMHu9ZtzxP9vl/69RVpCkBlZ3N7enoDXBwEAAA+YYitOilMVAAAAAElFTkSuQmCC
   :target: https://docs.pyansys.com/
   :alt: PyAnsys

.. |pypi| image:: https://img.shields.io/pypi/v/ansys-aedt-toolkits-antenna.svg?logo=python&logoColor=white
   :target: https://pypi.org/project/ansys-aedt-toolkits-antenna/

.. |PyPIact| image:: https://static.pepy.tech/badge/ansys-aedt-toolkits-antenna/month
   :target: https://www.pepy.tech/projects/ansys-aedt-toolkits-antenna

.. |PythonVersion| image:: https://img.shields.io/badge/python-3.12+-blue.svg
   :target: https://www.python.org/downloads/

.. |Nightly| image:: https://github.com/ansys/pyaedt-toolkits-antenna/actions/workflows/ci_cd_night.yml/badge.svg
   :target: https://github.com/ansys/pyaedt-toolkits-antenna/actions/workflows/ci_cd_night.yml/badge.svg

.. |coverage| image:: https://codecov.io/gh/ansys/pyaedt-toolkits-antenna/branch/main/graph/badge.svg
   :target: https://codecov.io/gh/ansys/pyaedt-toolkits-antenna

.. |MIT| image:: https://img.shields.io/badge/License-MIT-yellow.svg
   :target: https://opensource.org/licenses/MIT

.. |black| image:: https://img.shields.io/badge/code%20style-black-000000.svg?style=flat
  :target: https://github.com/psf/black
  :alt: black

The **Antenna Toolkit** designs antennas in `Ansys Electronics Desktop <https://www.ansys.com/products/electronics>`_
(AEDT). Pick an antenna, give it a target frequency, and the toolkit sizes it, builds it in
HFSS and plots the results. Use it from the desktop app, from AEDT, from the ``pyaedt antenna``
command line, or from Python. It requires AEDT 2025 R1 or later.

.. list-table::
   :widths: 50 50

   * - .. image:: https://raw.githubusercontent.com/ansys/pyaedt-toolkits-antenna/main/doc/source/_static/antenna_catalog_2.png
          :alt: Antenna catalog with Bowtie, Horn, Patch, Helix and more families

       **Choose from the catalog**
     - .. image:: https://raw.githubusercontent.com/ansys/pyaedt-toolkits-antenna/main/doc/source/_static/antenna_synthesis.png
          :alt: Synthesis view with antenna parameters and a dimensioned sketch

       **Synthesize from a frequency**
   * - .. image:: https://raw.githubusercontent.com/ansys/pyaedt-toolkits-antenna/main/doc/source/_static/bowtie_example.png
          :alt: Two bowtie antennas generated in the HFSS 3D modeler

       **Generate the model in HFSS**
     - .. image:: https://raw.githubusercontent.com/ansys/pyaedt-toolkits-antenna/main/doc/source/_static/get_results.png
          :alt: Realized gain cuts, S-parameters and a 3D far-field plot

       **Analyze gain and far fields**

Get started
~~~~~~~~~~~

Download the installer
----------------------

The easiest way to use the toolkit is the ready-to-run installer. Each
`release <https://github.com/ansys/pyaedt-toolkits-antenna/releases/latest>`_ includes:

* **Windows**: ``Antenna-Toolkit-Installer-windows.exe``
* **Ubuntu 22.04**: ``Antenna-Toolkit-Installer-ubuntu_22_04.zip``
* **Ubuntu 24.04**: ``Antenna-Toolkit-Installer-ubuntu_24_04.zip``

On Windows, run the installer and launch **Antenna Toolkit** from the Start menu. On Ubuntu,
unzip the archive, run ``./installer.sh`` and launch **Antenna Toolkit** from the applications
menu. The `installation guide <https://aedt.antenna.toolkit.docs.pyansys.com/version/stable/getting_started/installation.html>`_
lists the Linux prerequisites.

Install from PyPI
-----------------

To use the toolkit from Python or from the ``pyaedt antenna`` command line, install it with
`uv <https://docs.astral.sh/uv/>`_ in a virtual environment:

.. code:: bash

   uv venv
   uv pip install "ansys-aedt-toolkits-antenna[ui]"
   uv run pyaedt antenna synthesize bowtie --frequency 2.4

Install ``ansys-aedt-toolkits-antenna`` without the ``[ui]`` extra if you only need the Python API.

Run from source
---------------

To modify the toolkit, clone the repository and let `uv <https://docs.astral.sh/uv/>`_ create the
``.venv`` virtual environment with the UI and development dependencies:

.. code:: bash

   git clone https://github.com/ansys/pyaedt-toolkits-antenna
   cd pyaedt-toolkits-antenna
   uv sync --extra ui --group dev

Launch the desktop app from ``src/ansys/aedt/toolkits/antenna/run_toolkit.py``:

.. code:: bash

   uv run python src/ansys/aedt/toolkits/antenna/run_toolkit.py

To run the commands without ``uv run``, activate the environment first with
``source .venv/bin/activate`` on Linux or ``.venv\Scripts\activate`` on Windows.

See the `documentation <https://aedt.antenna.toolkit.docs.pyansys.com/version/stable/index.html>`_ for the user guide, CLI and API reference.
Report bugs and request features on the `Issues <https://github.com/ansys/pyaedt-toolkits-antenna/issues>`_
page, or ask questions in the `Ansys Developer forum <https://discuss.ansys.com/>`_.

License
~~~~~~~
MIT licensed. Using the toolkit requires a legally licensed copy of AEDT. See
`SECURITY.md <https://github.com/ansys/pyaedt-toolkits-antenna/blob/main/SECURITY.md>`_
for supported versions and how to report vulnerabilities.
