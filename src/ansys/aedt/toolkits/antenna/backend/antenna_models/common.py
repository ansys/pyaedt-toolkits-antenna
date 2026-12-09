# -*- coding: utf-8 -*-
#
# Copyright (C) 2023 - 2026 Synopsys, Inc. and ANSYS, Inc. All rights reserved.
# SPDX-License-Identifier: MIT
#
#
# Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the "Software"), to deal
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all
# copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
# OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
# SOFTWARE.

import copy

import ansys.aedt.core.generic.constants as constants
from ansys.aedt.core.generic.file_utils import generate_unique_name
from ansys.aedt.core.generic.general_methods import pyaedt_function_handler

from ansys.aedt.toolkits.antenna.backend.antenna_models.parameters import InputParameters
from ansys.aedt.toolkits.antenna.backend.antenna_models.parameters import Property
from ansys.aedt.toolkits.antenna.backend.antenna_models.parameters import SynthesisParameters
from ansys.aedt.toolkits.antenna.backend.antenna_models.standard_waveguide import StandardWaveguide as StandardWaveguide
from ansys.aedt.toolkits.antenna.backend.antenna_models.transmission_line import TransmissionLine as TransmissionLine
from ansys.aedt.toolkits.antenna.backend.models import properties


class CommonAntenna(object):
    """Provides base methods common to the antenna toolkit."""

    antenna_type = ""

    def __init__(self, default_input_parameters, *args, **kwargs):
        self._app = args[0]
        self._input_parameters = InputParameters(default_input_parameters)

        for k, v in kwargs.items():
            if k in default_input_parameters:
                setattr(self._input_parameters, k, copy.deepcopy(v))
            else:
                raise AttributeError(
                    f"{k} is not a valid parameter for this antenna. \n"
                    f"Accepted parameters are {str(list(default_input_parameters.keys()))}"
                )

        if self._input_parameters.length_unit is None:
            self._input_parameters.length_unit = properties.antenna.synthesis.length_unit

        if self._app:
            self._input_parameters.name = self._check_antenna_name(self._input_parameters.name)

        self.synthesis_parameters = SynthesisParameters()
        self.synthesis_parameters.name = self._input_parameters.name

        self.object_list = {}
        self.boundaries = {}
        self.excitations = {}
        self.mesh_operations = {}

        self.__excitation_type = None

    @property
    def excitation_type(self):
        """Excitation type.

        Returns
        -------
        str
        """
        return self.__excitation_type

    @property
    def material(self):
        """Material assigned.

        Returns
        -------
        str
        """
        return self._input_parameters.material

    @material.setter
    def material(self, value):
        self._input_parameters.material = value
        if self.object_list:
            parameters = self.synthesis()
            self.update_synthesis_parameters(parameters)
            self.set_variables_in_hfss()

    @property
    def frequency(self):
        """Center frequency.

        Returns
        -------
        float
        """
        return self._input_parameters.frequency

    @frequency.setter
    def frequency(self, value):
        self._input_parameters.frequency = value
        parameters = self.synthesis()
        self.update_synthesis_parameters(parameters)
        if self.object_list:
            self.set_variables_in_hfss()

    @property
    def frequency_unit(self):
        """Frequency units.

        Returns
        -------
        str
        """
        return self._input_parameters.frequency_unit

    @frequency_unit.setter
    def frequency_unit(self, value):
        self._input_parameters.frequency_unit = value
        parameters = self.synthesis()
        self.update_synthesis_parameters(parameters)
        if self.object_list:
            self.set_variables_in_hfss()

    @property
    def outer_boundary(self):
        """Outer boundary.

        Returns
        -------
        str
        """
        return self._input_parameters.outer_boundary

    @outer_boundary.setter
    def outer_boundary(self, value):
        self._input_parameters.outer_boundary = value
        if self.object_list:
            self._app.create_open_region(
                str(self.frequency) + self.frequency_unit,
                value,
            )

    @property
    def length_unit(self):
        """Length unit.

        Returns
        -------
        str
        """
        return self._input_parameters.length_unit

    @length_unit.setter
    def length_unit(self, value):
        self._input_parameters.length_unit = value
        parameters = self.synthesis()
        self.update_synthesis_parameters(parameters)
        if self.object_list:
            self.set_variables_in_hfss()

    @property
    def coordinate_system(self):
        """Reference coordinate system.

        Returns
        -------
        str
        """
        return self._input_parameters.coordinate_system

    @coordinate_system.setter
    def coordinate_system(self, value):
        self._input_parameters.coordinate_system = value
        for antenna_obj in self.object_list:
            self.object_list[antenna_obj].history().properties["Coordinate System"] = (
                self._input_parameters.coordinate_system
            )

    @property
    def name(self):
        """Antenna name.

        Returns
        -------
        str
        """
        return self._input_parameters.name

    @name.setter
    def name(self, value):
        if value != self.name and self.object_list:
            for antenna_obj in self.object_list:
                self.object_list[antenna_obj].group_name = value
            if len(list(self._app.modeler.oeditor.GetObjectsInGroup(self.name))) == 0:
                self._app.modeler.oeditor.Delete(["NAME:Selections", "Selections:=", self.name])
        self._input_parameters.name = value

    @property
    def origin(self):
        """Antenna origin.

        Returns
        -------
        list
        """
        return self._input_parameters.origin

    @origin.setter
    def origin(self, value):
        self._input_parameters.origin = value
        if self.object_list:
            parameters = self.synthesis()
            self.update_synthesis_parameters(parameters)
            self.set_variables_in_hfss()

    @pyaedt_function_handler()
    def create_lattice_pair(self, lattice_height=None, bottom_extend=False):
        """Create a lattice pair box.

        Parameters
        ----------
        lattice_height : str, optional
            Height of the lattice pair box.
        bottom_extend : bool, optional
            Whether to extend the lattice pair in the bottom side. The default is ``False``.

        Returns
        -------
        :class:`ansys.aedt.core.modeler.object3d.Object3d`
            3D object.

        Examples
        --------
        >>> from ansys.aedt.core import Hfss
        >>> from ansys.aedt.toolkits.antenna.backend.antenna_models.horn import Conical
        >>> hfss = Hfss()
        >>> horn = hfss.add_from_toolkit(Conical, draw=True)
        >>> horn = horn.create_lattice_pair(lattice_height="20mm")
        """
        if not lattice_height:
            light_speed = constants.SpeedOfLight  # m/s
            freq_hz = constants.unit_converter(self.frequency, "Freq", self.frequency_unit, "Hz")
            wavelength = light_speed / freq_hz
            lattice_height = str(wavelength / 10.0) + "meter"

        self.synthesis_parameters.add_parameter("lattice_height", lattice_height)

        hfss_parameter = self.synthesis_parameters.lattice_height.hfss_variable
        self._app[hfss_parameter] = self.synthesis_parameters.lattice_height.value

        bounding_box = self._app.modeler.get_group_bounding_box(self.name)
        bounding_dim = [
            abs(bounding_box[0] - bounding_box[3]),
            abs(bounding_box[1] - bounding_box[4]),
            abs(bounding_box[2] - bounding_box[5]),
        ]

        if bottom_extend:
            lattice_box = self._app.modeler.create_box(
                origin=[
                    str(bounding_box[0]) + self._app.modeler.model_units,
                    str(bounding_box[1]) + self._app.modeler.model_units,
                    str(bounding_box[2]) + self._app.modeler.model_units + "-" + hfss_parameter,
                ],
                sizes=[
                    str(bounding_dim[0]) + self._app.modeler.model_units,
                    str(bounding_dim[1]) + self._app.modeler.model_units,
                    str(bounding_dim[2]) + self._app.modeler.model_units + "+2*" + hfss_parameter,
                ],
                material="vacuum",
            )
        else:
            lattice_box = self._app.modeler.create_box(
                origin=[
                    str(bounding_box[0]) + self._app.modeler.model_units,
                    str(bounding_box[1]) + self._app.modeler.model_units,
                    str(bounding_box[2]) + self._app.modeler.model_units,
                ],
                sizes=[
                    str(bounding_dim[0]) + self._app.modeler.model_units,
                    str(bounding_dim[1]) + self._app.modeler.model_units,
                    str(bounding_dim[2]) + self._app.modeler.model_units + "+" + hfss_parameter,
                ],
                material="vacuum",
            )

        lattice1 = self._app.assign_lattice_pair(assignment=[lattice_box.bottom_face_x.id, lattice_box.top_face_x.id])
        self.boundaries[lattice1.name] = lattice1
        lattice2 = self._app.assign_lattice_pair(assignment=[lattice_box.bottom_face_y.id, lattice_box.top_face_y.id])
        self.boundaries[lattice2.name] = lattice2

        self.object_list[lattice_box.name] = lattice_box

        return lattice_box

    @pyaedt_function_handler()
    def create_3dcomponent(self, component_file=None, component_name=None, replace=False):
        """Create a 3D component of the antenna.

        Parameters
        ----------
        component_file : str, optional
            Full path to the A3DCOMP file. The default is the ``ansys.aedt.core`` folder.
        component_name : str, optional
            Name of the component. The default is the antenna name.
        replace : bool, optional
            Whether to eplace the antenna with a 3D component. The default is ``False``.

        Returns
        -------
        str
            Path of the 3D component file or
            :class:`ansys.aedt.core.modeler.components_3d.UserDefinedComponent`.

        Examples
        --------
        >>> from ansys.aedt.core import Hfss
        >>> from ansys.aedt.toolkits.antenna.backend.antenna_models.horn import Conical
        >>> hfss = Hfss()
        >>> horn = hfss.add_from_toolkit(Conical, draw=True)
        >>> horn = horn.create_3dcomponent()
        """
        if not component_file:
            from pathlib import Path

            component_file = str(Path(self._app.working_directory) / (self.name + ".a3dcomp"))
        if not component_name:
            component_name = self.name

        parameters = []
        for p in self.synthesis_parameters.__dict__.values():
            if isinstance(p, Property):
                parameters.append(p.hfss_variable)

        boundaries = list(self.boundaries.keys())
        if not boundaries:
            boundaries = [""]

        excitations = list(self.excitations.keys())

        if self.excitation_type and "Terminal" in self.excitation_type:
            for exc in self.excitations.values():
                if hasattr(exc, "children"):
                    for term in exc.children:
                        excitations.append(term)

        self._app.modeler.create_3dcomponent(
            input_file=component_file,
            name=component_name,
            variables_to_include=parameters,
            assignment=list(self.object_list.keys()),
            boundaries=boundaries,
            excitations=excitations,
            coordinate_systems=[self.coordinate_system],
            reference_coordinate_system=self.coordinate_system,
            component_outline="None",
        )

        if replace:
            user_defined_component = self._app.modeler.replace_3dcomponent(
                name=component_name,
                variables_to_include=parameters,
                assignment=list(self.object_list.keys()),
                boundaries=boundaries,
                excitations=excitations,
                coordinate_systems=[self.coordinate_system],
                reference_coordinate_system=self.coordinate_system,
            )
            if self._app.modeler.oeditor.GetObjectsInGroup(self.name).count == 0:
                self._app.modeler.oeditor.Delete(["NAME:Selections", "Selections:=", self.name])
            return user_defined_component
        return component_file

    @pyaedt_function_handler()
    def duplicate_along_line(self, vector, num_clones=2):
        """Duplicate the object along a line.

        Parameters
        ----------
        vector : list
            List of ``[x1 ,y1, z1]`` coordinates for the vector.
        num_clones : int, optional
            Number of clones. The default is ``2``.

        Returns
        -------
        dict
            Dictionary with the list of new objects.

        Examples
        --------
        >>> from ansys.aedt.core import Hfss
        >>> from ansys.aedt.toolkits.antenna.backend.antenna_models.horn import Conical
        >>> hfss = Hfss()
        >>> horn = hfss.add_from_toolkit(Conical, draw=True)
        >>> new_horn = horn.duplicate_along_line([10, 0, 0], 2)
        """
        new_objects = {}
        for i in range(0, num_clones - 1):
            new_objects["antenna" + str(i)] = []
        for component in self.object_list:
            _, output = self._app.modeler.duplicate_along_line(component, vector, num_clones)
            for i in range(0, num_clones - 1):
                new_objects["antenna" + str(i)].append(output[i])

        return new_objects

    @pyaedt_function_handler()
    def _update_parameters(self, parameters, length_unit):
        for param in parameters:
            self._app[param] = str(parameters[param]) + length_unit
        return True

    @pyaedt_function_handler()
    def synthesis(self):
        pass

    @pyaedt_function_handler()
    def _check_antenna_name(self, antenna_name=None):
        """Check if antenna name is repeated or assign a random antenna name."""
        if (
            not antenna_name
            or len(list(self._app.modeler.oeditor.GetObjectsInGroup(antenna_name))) > 0
            or any(antenna_name in variables for variables in list(self._app.variable_manager.variables.keys()))
        ):
            antenna_name = generate_unique_name(self.antenna_type)
            if self._app:
                while len(list(self._app.modeler.oeditor.GetObjectsInGroup(antenna_name))) > 0:
                    antenna_name = generate_unique_name(self.antenna_type)
        return antenna_name

    @pyaedt_function_handler()
    def update_synthesis_parameters(self, new_params):
        """Update the synthesis parameter from the antenna list."""
        for k, v in new_params.items():
            if hasattr(self.synthesis_parameters, k):
                param = getattr(self.synthesis_parameters, k)
                param.value = float(round(v, 6))
            else:
                self.synthesis_parameters.add_parameter(k, v)

    @pyaedt_function_handler()
    def set_variables_in_hfss(self, not_used=None):
        """Create HFSS design variables."""
        if not not_used:
            not_used = []
        for p in self.synthesis_parameters.__dict__.values():
            if isinstance(p, Property) and p.hfss_variable not in not_used:
                properties.antenna.parameters_hfss[p.name] = p.hfss_variable
                if "angle" in p.hfss_variable:
                    self._app[p.hfss_variable] = str(p.value) + "deg"
                elif "ratio" in p.hfss_variable or "num_sides" in p.hfss_variable:
                    self._app[p.hfss_variable] = str(p.value)
                else:
                    self._app[p.hfss_variable] = str(p.value) + self.length_unit

    @pyaedt_function_handler()
    def init_model(self):
        """Create a radiation boundary."""
        if self._input_parameters.outer_boundary:
            self._app.create_open_region(str(self.frequency) + self.frequency_unit, self.outer_boundary)

    @pyaedt_function_handler()
    def setup_hfss(self):
        """Set up an antenna in HFSS."""
        # Set global coordinates to assign excitations and boundaries.
        # This is needed because to compute the terminals, Global CS must be active

        active_cs = self.coordinate_system

        self._app.modeler.set_working_coordinate_system("Global")

        for obj_name in self.object_list.keys():
            if obj_name.startswith("PerfE") or obj_name.startswith("gnd_") or obj_name.startswith("ant_"):
                bound = self._app.assign_perfecte_to_sheets(obj_name)
                bound.name = "PerfE_" + obj_name
                self.boundaries[bound.name] = bound
            elif obj_name.startswith("coax"):
                obj = self.object_list[obj_name]
                face_id = obj.faces[0].edges[0].id
                for face in obj.faces:
                    if len(face.edges) == 2:
                        face_id = face.id
                        break
                coax_bound = self._app.assign_perfecte_to_sheets(face_id)
                coax_bound.name = "PerfE_" + obj_name
                self.boundaries[coax_bound.name] = coax_bound
                break

        port_count = 1
        for item in list(self.object_list.keys()):
            terminal_references = []
            port_lump = port = port_cap = None
            if "port_lump_{}".format(self.name) in item:
                port_lump = self.object_list[item]
                terminal_references = [
                    i
                    for i in port_lump.touching_objects
                    if self._app.modeler[i]
                    and (
                        self._app.modeler[i].object_type == "Sheet"
                        or self._app.materials[self._app.modeler[i].material_name].is_conductor()
                    )
                ]
                if len(terminal_references) > 1:
                    axis_dir = [[], []]
                    for edge in port_lump.edges:
                        if terminal_references[1] in self._app.modeler.get_bodynames_from_position(edge.midpoint):
                            axis_dir[1] = edge.midpoint
                        elif terminal_references[0] in self._app.modeler.get_bodynames_from_position(edge.midpoint):
                            axis_dir[0] = edge.midpoint
                    gnd_references = [
                        ref for ref in terminal_references if "gnd" in ref.lower() or "ground" in ref.lower()
                    ]
                    terminal_references = gnd_references if gnd_references else terminal_references[1:]

            elif "port_{}".format(self.name) in item:
                port = self.object_list[item]
                for item_cap in list(self.object_list.keys()):
                    if "port_cap_{}".format(self.name) in item_cap:
                        port_cap = self.object_list[item_cap]

            if port_lump:
                port1 = self._app.lumped_port(
                    assignment=item,
                    reference=terminal_references,
                    impedance=50,
                    name="port_" + self.name + "_" + str(port_count),
                    renormalize=True,
                    deembed=False,
                )

                self.excitations[port1.name] = port1
                port_count += 1

                if self._app.solution_type == "Terminal":
                    self.__excitation_type = "Terminal_Lumped"
                else:
                    self._app.solution_type = "Modal_Lumped"

            elif port:
                if self._app.solution_type == "Terminal" and port_cap:
                    terminal_references = port_cap.name
                port1 = self._app.wave_port(
                    assignment=port,
                    reference=terminal_references,
                    name="port_" + self.name + "_" + str(port_count),
                )
                self.excitations[port1.name] = port1
                port_count += 1

                if self._app.solution_type == "Terminal":
                    self.__excitation_type = "Terminal_Waveport"
                else:
                    self._app.solution_type = "Modal_Waveport"

        self._app.modeler.set_working_coordinate_system(active_cs)
        return True
