#pragma once
#include <vector>
#include <map>
#include <algorithm>
#include "Memoria.h"

struct Bloque{
    int dir;
    int tam;
    Proceso p;
};
struct BloqueVisual {
    int direccion;
    int tamano;
    int idProceso;
    int tamanoSolicitado;
    int cuantoRestante;
    bool ocupado;
};

class Buddy : public Memoria{
private:
    int ordenMax;
    vector<vector<int>> libres;
    map<int, Bloque> ocupados;
    int orden(int kb) const{
        int k = 0;
        while ((1 << k) < kb) k++;
        return k;
    }
public:
    Buddy(int memoriaTotal){
        ordenMax = orden(memoriaTotal);
        libres.resize(ordenMax + 1);
        libres[ordenMax].push_back(0);
    }

    bool planificar(int tamanoSolicitado, int& direccion, int& tamanoOrigen, int& tamanoDestino) const {
        int k = orden(max(tamanoSolicitado, SPLIT_MIN));
        int j = k;
        while (j <= ordenMax && libres[j].empty())
            j++;
        if (j > ordenMax)
            return false;

        direccion = libres[j].back();
        tamanoOrigen = 1 << j;
        tamanoDestino = 1 << k;
        return true;
    }

    int libreTotal() const override{
        int total = 0;
        for (int i = 0; i <= ordenMax; i++)
            total += libres[i].size() * (1 << i);
        return total;
    }
    bool asignar(const Proceso &p) override{
        int k = orden(max(p.tamano, SPLIT_MIN));
        int j = k;
        while (j <= ordenMax && libres[j].empty()) j++;
        if (j > ordenMax) return false;
        int dir = libres[j].back();
        libres[j].pop_back();
        while(j > k){
            j--;
            libres[j].push_back(dir + (1 << j));
        }
        ocupados[p.id] = {dir, 1 << k, p};
        return true;
    }
    void liberar(int id) override {
        auto it = ocupados.find(id);
        if (it == ocupados.end()) return;
        int dir = it->second.dir;
        int k = orden(it->second.tam);
        ocupados.erase(it);
        while(k < ordenMax){
            int buddy = dir ^ (1 << k);
            auto b = find(libres[k].begin(), libres[k].end(), buddy);
            if (b == libres[k].end()) break;
            libres[k].erase(b);
            dir = min(dir, buddy);
            k++;
        }
        libres[k].push_back(dir);
    }
    void actualizarCuanto(int id, int cuanto) override{
        auto it = ocupados.find(id);
        if (it != ocupados.end()) it->second.p.cuanto = cuanto;
    }
    string estado() const override{
        map<int, string> bloques;
        for (const auto& par : ocupados) {
            const Bloque& b = par.second;
            int frag = b.tam - b.p.tamano;
            string t = pts(b.p);
            if (frag > 0) t = "[" + t + " " + to_string(b.tam) + "]";
            bloques[b.dir] = t;
        }
        for (int i=0; i <= ordenMax; i++)
            for (int dir : libres[i])
                bloques[dir] = "[0," + to_string(1 << i) + ",0]";
        int mitad = 1 << (ordenMax - 1);
        string s;
        for (const auto &par : bloques){
            if (par.first == mitad) s += " |  ";
            s += par.second + " ";
        }
        return s;
    }
    vector<BloqueVisual> bloquesVisuales() const {
        vector<BloqueVisual> resultado;
        for (const auto& par : ocupados) {
            const Bloque& b = par.second;
            resultado.push_back({b.dir, b.tam, b.p.id, b.p.tamano, b.p.cuanto, true});
        }
        for (int i = 0; i <= ordenMax; ++i)
            for (int dir : libres[i])
                resultado.push_back({dir, 1 << i, 0, 0, 0, false});
        sort(resultado.begin(), resultado.end(),
             [](const BloqueVisual& a, const BloqueVisual& b) { return a.direccion < b.direccion; });
        return resultado;
    }
};

